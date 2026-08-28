import { useEffect, useState } from 'react';
import { Modal } from '../Modal/Modal';
import { Button } from '../Button/Button';
import { MailIcon } from '../icons/MailIcon';
import { toAuthErrorMessage } from '../../utils/authErrorMessage';
import './EmailVerifyModal.css';

const RESEND_COOLDOWN_SEC = 60;

interface Notice {
  tone: 'ok' | 'error';
  text: string;
}

interface EmailVerifyModalProps {
  open: boolean;
  email: string;
  onClose: () => void;
  onGoLogin: () => void;
  onResend: (email: string) => Promise<void>;
}

export function EmailVerifyModal({
  open,
  email,
  onClose,
  onGoLogin,
  onResend,
}: EmailVerifyModalProps) {
  const [sending, setSending] = useState(false);
  const [cooldown, setCooldown] = useState(0);
  const [notice, setNotice] = useState<Notice | null>(null);

  useEffect(() => {
    setSending(false);
    setCooldown(0);
    setNotice(null);
  }, [email]);

  useEffect(() => {
    if (cooldown <= 0) return;
    const id = window.setTimeout(() => setCooldown((sec) => sec - 1), 1000);
    return () => window.clearTimeout(id);
  }, [cooldown]);

  const handleResend = async () => {
    if (sending || cooldown > 0) return;
    setSending(true);
    setNotice(null);
    try {
      await onResend(email);
      setNotice({ tone: 'ok', text: '인증 메일을 다시 보냈어요.' });
      setCooldown(RESEND_COOLDOWN_SEC);
    } catch (err) {
      setNotice({
        tone: 'error',
        text: toAuthErrorMessage(err, '메일을 보내지 못했어요. 잠시 후 다시 시도해 주세요.'),
      });
    } finally {
      setSending(false);
    }
  };

  const resendLabel = sending
    ? '보내는 중…'
    : cooldown > 0
      ? `다시 보내기 (${cooldown}초)`
      : '인증 메일 다시 보내기';

  return (
    <Modal open={open} onClose={onClose} title="이메일을 확인해 주세요">
      <div className="email-verify">
        <span className="email-verify__icon" aria-hidden="true">
          <MailIcon size={26} />
        </span>

        <p className="email-verify__lead">
          <strong>{email}</strong>
          <br />위 주소로 인증 링크를 보냈어요.
        </p>

        <p className="email-verify__desc">
          메일함에서 링크를 누르면 가입이 완료됩니다. 메일이 보이지 않으면 스팸함도 확인해 주세요.
        </p>

        {notice && (
          <p
            className={`email-verify__notice email-verify__notice--${notice.tone}`}
            role={notice.tone === 'error' ? 'alert' : 'status'}
          >
            {notice.text}
          </p>
        )}

        <div className="email-verify__actions">
          <Button variant="outline" fullWidth onClick={handleResend} disabled={sending || cooldown > 0}>
            {resendLabel}
          </Button>
          <Button variant="primary" fullWidth onClick={onGoLogin}>
            로그인하러 가기
          </Button>
        </div>
      </div>
    </Modal>
  );
}
