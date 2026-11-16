import { ClipboardList, ChartNoAxesCombined, Coins, Gift, Tag, LayoutGrid, Bookmark, Search, Plus, ArrowUpRight, ArrowRight, Clock, X, SlidersHorizontal, Smartphone, Check, ChevronRight, Copy, Pencil, Trash2, RefreshCw, CheckCircle2, CalendarDays, CircleHelp, Inbox, Sparkles, Link2, LoaderCircle } from 'lucide-react';
const icons = { clipboard: ClipboardList, chart: ChartNoAxesCombined, coins: Coins, gift: Gift, tag: Tag, grid: LayoutGrid, bookmark: Bookmark, search: Search, plus: Plus, external: ArrowUpRight, arrow: ArrowRight, clock: Clock, close: X, filter: SlidersHorizontal, phone: Smartphone, check: Check, chevron: ChevronRight, copy: Copy, edit: Pencil, delete: Trash2, refresh: RefreshCw, success: CheckCircle2, calendar: CalendarDays, help: CircleHelp, inbox: Inbox, sparkles: Sparkles, link: Link2, loading: LoaderCircle };
export function Icon({ name, size = 20, className = '' }: { name: string; size?: number; className?: string }) {
  const Component = icons[name as keyof typeof icons] || Gift;
  return <Component size={size} strokeWidth={1.7} className={className} aria-hidden="true" />;
}
export function Clover({ className = '' }: { className?: string }) {
  return <svg className={className} viewBox="0 0 100 100" fill="currentColor" aria-hidden="true"><path d="M50 45C17 2 0 38 35 50C0 62 17 98 50 55C83 98 100 62 65 50C100 38 83 2 50 45Z" /></svg>;
}
