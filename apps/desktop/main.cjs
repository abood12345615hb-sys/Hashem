// تطبيق سطح المكتب (Windows): يغلّف نفس واجهة الويب مع وصول للملفات (النسخ الاحتياطي) والكاميرا والطباعة
const { app, BrowserWindow, protocol, net, ipcMain, dialog, shell, session, Menu } = require('electron')
const path = require('node:path')
const fs = require('node:fs')
const { pathToFileURL } = require('node:url')

// بروتوكول app:// آمن وقياسي: يعمل معه localStorage و IndexedDB والكاميرا وطلبات Supabase
protocol.registerSchemesAsPrivileged([
  { scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true, corsEnabled: true, stream: true } },
])

const WEB_DIR = app.isPackaged ? path.join(process.resourcesPath, 'web') : path.join(__dirname, '..', 'web', 'dist')
const MIME = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.webmanifest': 'application/manifest+json', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.webp': 'image/webp', '.ico': 'image/x-icon', '.woff2': 'font/woff2', '.wasm': 'application/wasm',
}
const CFG_FILE = () => path.join(app.getPath('userData'), 'config.json')
const readCfg = () => { try { return JSON.parse(fs.readFileSync(CFG_FILE(), 'utf8')) } catch { return {} } }
const writeCfg = (c) => fs.writeFileSync(CFG_FILE(), JSON.stringify(c, null, 2))

function backupDir() {
  const dir = readCfg().backupDir || path.join(app.getPath('documents'), 'HashimERP-Backups')
  fs.mkdirSync(dir, { recursive: true })
  return dir
}
// اسم ملف فقط (يمنع الكتابة خارج مجلد النسخ)
function safeName(name) {
  const n = path.basename(String(name))
  if (!/^[\w.\-]+\.(hbk|gz|json)$/i.test(n)) throw new Error('اسم ملف غير صالح')
  return n
}

// بدونه لا تظهر إشعارات ويندوز باسم التطبيق (يطابق appId في package.json)
app.setAppUserModelId('com.hashim.erp')

// خطأ في العملية الرئيسية: يُسجَّل في ملف بدل نافذة ويندوز المليئة بالرموز التي يعرضها Electron افتراضياً
const logError = (e) => { try { fs.appendFileSync(path.join(app.getPath('userData'), 'errors.log'), `${new Date().toISOString()} v${app.getVersion()} ${e?.stack ?? e}\n`) } catch { /* القرص ممتلئ أو ممنوع */ } }
process.on('uncaughtException', logError)
process.on('unhandledRejection', logError)

// صفحة مفهومة عند تعذر فتح ملفات البرنامج (تثبيت ناقص أو حذفها برنامج الحماية)
const brokenInstall = () => new Response(`<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><title>هاشم للطيب</title>
<body style="margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#faf6ee;color:#2e2014;font-family:'Segoe UI',Tahoma,sans-serif">
<div style="max-width:460px;padding:28px;background:#fff;border:1px solid #e8d9b5;border-radius:16px;line-height:1.9"><h1 style="margin:0 0 8px;font-size:20px">ملفات البرنامج ناقصة</h1>
<p style="margin:0">أغلق البرنامج ثم ثبّته من جديد من الموقع. إن تكرر ذلك فأضف مجلد البرنامج إلى استثناءات برنامج الحماية.</p></div></body></html>`,
{ status: 200, headers: { 'Content-Type': 'text/html; charset=utf-8' } })

let win = null
if (!app.requestSingleInstanceLock()) app.quit()
app.on('second-instance', () => { if (win) { if (win.isMinimized()) win.restore(); win.focus() } })

function createWindow() {
  win = new BrowserWindow({
    width: 1366, height: 860, minWidth: 1000, minHeight: 640, show: false,
    title: 'هاشم للطيب', backgroundColor: '#faf6ee', autoHideMenuBar: true,
    icon: path.join(__dirname, 'build', 'icon.png'),
    webPreferences: { preload: path.join(__dirname, 'preload.cjs'), contextIsolation: true, sandbox: true, nodeIntegration: false, spellcheck: false, devTools: !app.isPackaged },
  })
  win.once('ready-to-show', () => { win.maximize(); win.show() })
  win.loadURL('app://hashim/')

  // الروابط الخارجية تُفتح في المتصفح الافتراضي
  win.webContents.setWindowOpenHandler(({ url }) => {
    if (/^https?:\/\//.test(url)) shell.openExternal(url)
    return { action: 'deny' }
  })
  win.webContents.on('will-navigate', (e, url) => { if (!url.startsWith('app://')) { e.preventDefault(); if (/^https?:/.test(url)) shell.openExternal(url) } })
  win.on('closed', () => { win = null })
  // توقف محرك العرض (ذاكرة أو تعريف شاشة): يُعاد فتح الصفحة بدل شاشة بيضاء
  win.webContents.on('render-process-gone', (_e, d) => { logError(`render-process-gone ${d.reason}`); if (win && d.reason !== 'clean-exit') win.reload() })
}

app.whenReady().then(() => {
  protocol.handle('app', (req) => {
    const { pathname } = new URL(req.url)
    let file = path.normalize(path.join(WEB_DIR, decodeURIComponent(pathname)))
    if (file !== WEB_DIR && !file.startsWith(WEB_DIR + path.sep)) return new Response('forbidden', { status: 403 })
    if (!fs.existsSync(file) || fs.statSync(file).isDirectory()) file = path.join(WEB_DIR, 'index.html') // توجيه الصفحات (SPA)
    if (!fs.existsSync(file)) return brokenInstall()
    // نوع الملف يُحدَّد هنا: على بعض أجهزة ويندوز يكون نوع ‎.js‎ أو ‎.html‎ في سجل النظام خاطئاً (text/plain) فتظهر الصفحة كنص برمجي
    return net.fetch(pathToFileURL(file).toString()).then((r) => {
      const type = MIME[path.extname(file).toLowerCase()]
      if (!type) return r
      const headers = new Headers(r.headers)
      headers.set('Content-Type', type)
      return new Response(r.body, { status: r.status, headers })
    }).catch((e) => { logError(e); return brokenInstall() })
  })

  // الكاميرا (مسح الباركود) والإشعارات والحافظة فقط
  const allowed = new Set(['media', 'clipboard-sanitized-write', 'notifications', 'fullscreen'])
  session.defaultSession.setPermissionRequestHandler((_wc, perm, cb) => cb(allowed.has(perm)))
  session.defaultSession.setPermissionCheckHandler((_wc, perm) => allowed.has(perm))

  Menu.setApplicationMenu(Menu.buildFromTemplate([
    { label: 'عرض', submenu: [{ role: 'reload', label: 'تحديث' }, { role: 'togglefullscreen', label: 'ملء الشاشة' },
      { role: 'zoomIn', label: 'تكبير' }, { role: 'zoomOut', label: 'تصغير' }, { role: 'resetZoom', label: 'الحجم الأصلي' },
      // أدوات المطور في نسخة التطوير فقط (لا تظهر في النسخة المثبّتة لدى المستخدمين)
      ...(app.isPackaged ? [] : [{ type: 'separator' }, { role: 'toggleDevTools', label: 'أدوات المطور' }])] },
  ]))
  createWindow()
})
app.on('window-all-closed', () => app.quit())

// ───────────── النسخ الاحتياطي في الجهاز ─────────────
ipcMain.on('app:version', (e) => { e.returnValue = app.getVersion() })
ipcMain.handle('backup:folder', () => backupDir())
ipcMain.handle('backup:choose', async () => {
  const r = await dialog.showOpenDialog(win, { title: 'اختر مجلد النسخ الاحتياطي', properties: ['openDirectory', 'createDirectory'], defaultPath: backupDir() })
  if (r.canceled || !r.filePaths[0]) return null
  writeCfg({ ...readCfg(), backupDir: r.filePaths[0] })
  return backupDir()
})
ipcMain.handle('backup:open', () => shell.openPath(backupDir()))
ipcMain.handle('backup:list', () => {
  const dir = backupDir()
  return fs.readdirSync(dir).filter((n) => /\.(hbk|gz|json)$/i.test(n)).map((name) => {
    const st = fs.statSync(path.join(dir, name))
    return { name, size: st.size, date: st.mtime.toISOString() }
  })
})
ipcMain.handle('backup:write', (_e, name, data) => {
  const file = path.join(backupDir(), safeName(name))
  fs.writeFileSync(file + '.tmp', Buffer.from(data))
  fs.renameSync(file + '.tmp', file) // كتابة آمنة: لا ملف ناقص إن انقطع الكهرباء
})
ipcMain.handle('backup:read', (_e, name) => new Uint8Array(fs.readFileSync(path.join(backupDir(), safeName(name)))))
ipcMain.handle('backup:remove', (_e, name) => fs.unlinkSync(path.join(backupDir(), safeName(name))))
