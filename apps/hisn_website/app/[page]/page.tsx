import { notFound } from 'next/navigation';
import Site from '../site';

const pages = ['features', 'download', 'installation', 'privacy', 'terms', 'contact'];
export function generateStaticParams() { return pages.map(page => ({ page })); }
export default async function Page({ params }: { params: Promise<{page:string}> }) {
  const { page } = await params;
  if (!pages.includes(page)) notFound();
  return <Site page={page} />;
}
