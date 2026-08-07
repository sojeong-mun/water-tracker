import { useNavigate } from 'react-router-dom';
import { NavItem } from '../NavItem/NavItem';
import { HomeIcon } from '../icons/HomeIcon';
import { ChartIcon } from '../icons/ChartIcon';
import { UserIcon } from '../icons/UserIcon';
import { DropletIcon } from '../icons/DropletIcon';
import './SidebarNav.css';

interface SidebarNavProps {
  active: 'home' | 'report' | 'my';
}

export function SidebarNav({ active }: SidebarNavProps) {
  const navigate = useNavigate();

  return (
    <nav className="sidebar-nav">
      <div className="sidebar-nav__logo">
        <span className="sidebar-nav__logo-chip">
          <DropletIcon size={15} />
        </span>
        <span className="sidebar-nav__logo-text">하루한잔</span>
      </div>
      <div className="sidebar-nav__menu">
        <NavItem icon={<HomeIcon size={17} />} label="홈" active={active === 'home'} onClick={() => navigate('/')} />
        <NavItem icon={<ChartIcon size={17} />} label="리포트" active={active === 'report'} onClick={() => navigate('/report')} />
        <NavItem icon={<UserIcon size={17} />} label="내 정보" active={active === 'my'} onClick={() => navigate('/mypage')} />
      </div>
    </nav>
  );
}
