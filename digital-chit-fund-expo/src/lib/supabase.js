import 'react-native-url-polyfill/auto';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { createClient } from '@supabase/supabase-js';

// TODO: Replace these with your actual Supabase Project URL and Anon Key
const supabaseUrl = 'https://suyazakfpyhwethhvszg.supabase.co';
const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN1eWF6YWtmcHlod2V0aGh2c3pnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc5NTYzNjMsImV4cCI6MjA5MzUzMjM2M30.H519cjXv3zVGoqsaRva9DUvy7I16UkhXhwwSzZ29lZc';

export const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    storage: AsyncStorage,
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: false,
  },
});
