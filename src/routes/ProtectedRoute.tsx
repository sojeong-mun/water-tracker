import { Navigate } from 'react-router-dom';
import { useAuth } from '../contexts/AuthContext';
import './ProtectedRoute.css';

export function ProtectedRoute({ children }: { children: React.ReactNode }) {
  const { user, loading } = useAuth();

  if (loading) {
    return (
      <div className="loading-screen">
        <div className="loading-screen__inner">
          <div className="loading-screen__cup">
            <div className="loading-screen__cup-fill" />
          </div>
          <h1 className="loading-screen__title">마셔야지</h1>
          <p className="loading-screen__desc">오늘 기록을 불러오는 중…</p>
          <div className="loading-screen__dots">
            <span className="loading-screen__dot" />
            <span className="loading-screen__dot" />
            <span className="loading-screen__dot" />
          </div>
        </div>
      </div>
    );
  }

  if (!user) return <Navigate to="/login" replace />;

  return <>{children}</>;
}
