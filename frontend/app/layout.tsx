import type { Metadata, Viewport } from 'next';
import './globals.css';
export const metadata: Metadata = { title: 'فِراسة | Firasah', description: 'A clearer picture of family digital habits.', manifest: '/manifest.webmanifest', appleWebApp: { capable: true, title: 'Firasah', statusBarStyle: 'default' }, icons: { apple: '/icon-192.png' } };
export const viewport: Viewport = { themeColor: '#174b3e', viewportFit: 'cover' };
export default function RootLayout({children}:{children:React.ReactNode}) {return <html lang="en"><body>{children}</body></html>}
