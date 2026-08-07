import { useNavigate } from 'react-router-dom';
import { NavItem } from '../NavItem/NavItem';
import { HomeIcon } from '../icons/HomeIcon';
import { ChartIcon } from '../icons/ChartIcon';
import { UserIcon } from '../icons/UserIcon';
import './TabBar.css';

interface TabBarProps {
  active: 'home' | 'report' | 'my';
}

export function TabBar({ active }: TabBarProps) {
  const navigate = useNavigate();

  return (
    <nav className="tab-bar">
      <NavItem icon={<HomeIcon />} label="홈" active={active === 'home'} orientation="column" onClick={() => navigate('/')} />
      <NavItem icon={<ChartIcon />} label="리포트" active={active === 'report'} orientation="column" onClick={() => navigate('/report')} />
      <NavItem icon={<UserIcon />} label="내 정보" active={active === 'my'} orientation="column" onClick={() => navigate('/mypage')} />
    </nav>
  );
}
