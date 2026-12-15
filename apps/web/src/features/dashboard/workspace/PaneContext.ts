import { createContext, useContext } from 'react'
/** true عندما تكون الصفحة معروضة داخل قسم من مساحة العمل */
export const PaneContext = createContext(false)
export const useInPane = () => useContext(PaneContext)
