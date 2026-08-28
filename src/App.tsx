import { AuthProvider } from './contexts/AuthContext';
import { Router } from './routes/Router';
import { WaterReminder } from './features/notifications/WaterReminder';

export default function App() {
  return (
    <AuthProvider>
      <WaterReminder />
      <Router />
    </AuthProvider>
  );
}
