import { type ReactNode } from 'react';
import { SidebarNav } from '../SidebarNav/SidebarNav';
import { TabBar } from '../TabBar/TabBar';
import './AppShell.css';

interface AppShellProps {
  active: 'home' | 'report' | 'my';
  children: ReactNode;
}

export function AppShell({ active, children }: AppShellProps) {
  return (
    <div className="app-shell-wrapper">
      <div className="app-shell">
        <div className="app-shell__sidebar">
          <SidebarNav active={active} />
        </div>
        <main className="app-shell__content">{children}</main>
        <div className="app-shell__tabbar">
          <TabBar active={active} />
        </div>
      </div>
    </div>
  );
}
