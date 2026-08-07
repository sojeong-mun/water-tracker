import { Button } from '../Button/Button';
import { GoogleIcon } from '../icons/GoogleIcon';
import { KakaoIcon } from '../icons/KakaoIcon';
import './SocialButton.css';

interface SocialButtonProps {
  provider: 'google' | 'kakao';
  label?: string;
  onClick?: () => void;
}

const defaults = {
  google: { label: 'Google로 계속', Icon: GoogleIcon },
  kakao: { label: '카카오로 계속', Icon: KakaoIcon },
};

export function SocialButton({ provider, label, onClick }: SocialButtonProps) {
  const { label: defaultLabel, Icon } = defaults[provider];

  return (
    <Button
      variant="outline"
      fullWidth
      leadingIcon={<Icon />}
      onClick={onClick}
      type="button"
      className="social-btn"
    >
      {label ?? defaultLabel}
    </Button>
  );
}
