import { lazy, type ComponentType, type LazyExoticComponent } from 'react'
import {
  ShoppingCart, FileText, PackagePlus, Tags, Warehouse, Wallet, BookOpen, Users, Truck, Banknote, BarChart3, Contact,
  type LucideIcon,
} from 'lucide-react'

export interface WorkspaceView {
  id: string; ar: string; en: string; path: string; module: string; action?: string; icon: LucideIcon
  component: LazyExoticComponent<ComponentType>
}

const view = (id: string, ar: string, en: string, path: string, module: string, icon: LucideIcon,
  load: () => Promise<{ default: ComponentType }>, action?: string): WorkspaceView =>
  ({ id, ar, en, path, module, icon, action, component: lazy(load) })

export const WORKSPACE_VIEWS: WorkspaceView[] = [
  view('pos', 'نقطة البيع', 'POS', '/pos', 'pos', ShoppingCart, () => import('@/features/pos/pages/PosPage')),
  view('sales', 'فواتير المبيعات', 'Sales', '/sales', 'sales', FileText, () => import('@/features/sales/pages/InvoicesListPage')),
  view('purchases', 'المشتريات', 'Purchases', '/purchases', 'purchases', PackagePlus, () => import('@/features/purchases/pages/PurchasesListPage')),
  view('products', 'الأصناف', 'Products', '/products', 'products', Tags, () => import('@/features/products/pages/ProductsListPage')),
  view('stock', 'المخزون', 'Stock', '/inventory/branches', 'inventory', Warehouse, () => import('@/features/inventory/pages/StockPage').then((m) => ({ default: m.BranchStockPage }))),
  view('vouchers', 'سندات القبض والصرف', 'Vouchers', '/vouchers', 'vouchers', Wallet, () => import('@/features/finance/pages/VouchersPage')),
  view('journal', 'القيود اليومية', 'Journal', '/accounting/journal', 'accounting', BookOpen, () => import('@/features/accounting/pages/JournalPage')),
  view('statement', 'كشف حساب عميل/مورد', 'Statement', '/accounting/party-statement', 'accounting', Contact, () => import('@/features/accounting/pages/PartyStatementPage')),
  view('customers', 'العملاء', 'Customers', '/customers', 'customers', Users, () => import('@/features/lookups/pages/LookupPages').then((m: any) => ({ default: m.CustomersPage }))),
  view('suppliers', 'الموردون', 'Suppliers', '/suppliers', 'suppliers', Truck, () => import('@/features/lookups/pages/LookupPages').then((m: any) => ({ default: m.SuppliersPage }))),
  view('expenses', 'المصروفات', 'Expenses', '/expenses', 'expenses', Banknote, () => import('@/features/expenses/pages/ExpensesPage')),
  view('reports', 'التقارير', 'Reports', '/reports', 'reports', BarChart3, () => import('@/features/reports/pages/ReportsHubPage')),
]
