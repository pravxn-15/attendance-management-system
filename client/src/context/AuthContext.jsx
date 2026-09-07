import { createContext, useContext, useEffect, useState, useCallback } from 'react';
import { authService } from '../services/authService';
const Ctx = createContext(null);
export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => { try { return JSON.parse(localStorage.getItem('user')); } catch { return null; } });
  const [token, setToken] = useState(localStorage.getItem('token'));
  const [loading, setLoading] = useState(!!token);
  useEffect(() => {
    let c = false;
    (async () => {
      if (!token) { setLoading(false); return; }
      try { const me = await authService.me(); if (!c) { const s = { id: me._id, email: me.email, role: me.role }; setUser(s); localStorage.setItem('user', JSON.stringify(s)); } }
      catch { if (!c) logout(); }
      finally { if (!c) setLoading(false); }
    })();
    return () => { c = true; };
  }, [token]);
  const login = useCallback(async (creds) => {
    const { user: u, token: t } = await authService.login(creds);
    localStorage.setItem('token', t); localStorage.setItem('user', JSON.stringify(u)); setToken(t); setUser(u);
    return u;
  }, []);
  const logout = useCallback(() => { localStorage.clear(); setToken(null); setUser(null); }, []);
  return <Ctx.Provider value={{ user, token, login, logout, loading }}>{children}</Ctx.Provider>;
}
export const useAuth = () => { const c = useContext(Ctx); if (!c) throw new Error('useAuth outside AuthProvider'); return c; };
