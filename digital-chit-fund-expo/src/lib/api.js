// Central API config
export const PROJECT_ID = 'suyazakfpyhwethhvszg';
export const API_BASE = `https://${PROJECT_ID}.supabase.co/functions/v1/make-server-ca64c5bf`;

export const apiHeaders = (token) => ({
  'Content-Type': 'application/json',
  'Authorization': `Bearer ${token}`,
});
