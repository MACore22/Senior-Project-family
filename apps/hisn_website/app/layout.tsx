import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'حِصن | مساحة آمنة لعالمك الرقمي',
  description: 'حِصن مساحة تساعد العائلات على فهم عاداتها الرقمية بشفافية واهتمام.',
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="ar" dir="rtl"><body>{children}</body></html>;
}
