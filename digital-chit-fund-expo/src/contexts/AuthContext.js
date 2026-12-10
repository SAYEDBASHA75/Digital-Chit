import React, { createContext, useState, useEffect, useContext } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { supabase } from '../lib/supabase';
import { API_BASE, apiHeaders } from '../lib/api';

const AuthContext = createContext({});

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(null);
  const [session, setSession] = useState(null);
  const [accessToken, setAccessToken] = useState('');
  const [userRole, setUserRole] = useState('member');
  const [profile, setProfile] = useState(null);
  const [isLoading, setIsLoading] = useState(true);

  const fetchProfile = async (token) => {
    try {
      const res = await fetch(`${API_BASE}/auth/profile`, { headers: apiHeaders(token) });
      if (res.ok) {
        const data = await res.json();
        setProfile(data);
        const role = data.role === 'admin' ? 'admin' : 'member';
        setUserRole(role);
        await AsyncStorage.setItem('chitfund_role', role);
      }
    } catch (e) {
      const cached = await AsyncStorage.getItem('chitfund_role');
      if (cached) setUserRole(cached);
    }
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      setIsLoading(false);
    }, 2000);

    supabase.auth.getSession().then(({ data: { session } }) => {
      clearTimeout(timer);
      setSession(session);
      setUser(session?.user ?? null);
      if (session?.access_token) {
        setAccessToken(session.access_token);
        fetchProfile(session.access_token);
      }
      setIsLoading(false);
    }).catch(() => {
      clearTimeout(timer);
      setIsLoading(false);
    });

    const { data: authListener } = supabase.auth.onAuthStateChange(async (event, session) => {
      setSession(session);
      setUser(session?.user ?? null);
      if (session?.access_token) {
        setAccessToken(session.access_token);
        fetchProfile(session.access_token);
      } else {
        setAccessToken('');
        setProfile(null);
        setUserRole('member');
      }
      setIsLoading(false);
    });

    return () => { authListener.subscription.unsubscribe(); };
  }, []);

  const signOut = async () => {
    await supabase.auth.signOut();
    await AsyncStorage.removeItem('chitfund_role');
  };

  return (
    <AuthContext.Provider value={{ session, user, accessToken, userRole, profile, isLoading, signOut }}>
      {children}
    </AuthContext.Provider>
  );
};

export const useAuth = () => useContext(AuthContext);
