import React, { useState } from 'react';
import {
  View, Text, TextInput, TouchableOpacity, StyleSheet,
  ActivityIndicator, Alert, KeyboardAvoidingView, Platform,
  ScrollView, Modal, FlatList,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { supabase } from '../lib/supabase';
import { useLanguage, LANGUAGES } from '../contexts/LanguageContext';

export default function AuthScreen() {
  const { t, lang, setLang, currentLanguage } = useLanguage();

  // ── Sign In state ──
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPwd, setShowPwd] = useState(false);
  const [loading, setLoading] = useState(false);

  // ── Sign Up state ──
  const [showSignUp, setShowSignUp] = useState(false);
  const [signUpEmail, setSignUpEmail] = useState('');
  const [signUpPassword, setSignUpPassword] = useState('');
  const [signUpConfirm, setSignUpConfirm] = useState('');
  const [signUpName, setSignUpName] = useState('');
  const [signUpRole, setSignUpRole] = useState('member');
  const [signUpLoading, setSignUpLoading] = useState(false);
  const [signUpError, setSignUpError] = useState('');
  const [showSignUpPwd, setShowSignUpPwd] = useState(false);

  // ── Forgot Password state ──
  const [showReset, setShowReset] = useState(false);
  const [resetEmail, setResetEmail] = useState('');
  const [resetLoading, setResetLoading] = useState(false);
  const [resetSent, setResetSent] = useState(false);

  // ── Language picker state ──
  const [showLangPicker, setShowLangPicker] = useState(false);

  // ── Sign In ──
  const signIn = async () => {
    if (!email.trim() || !password) {
      Alert.alert('Error', 'Please enter your email and password.');
      return;
    }
    setLoading(true);
    const { error } = await supabase.auth.signInWithPassword({
      email: email.trim().toLowerCase(),
      password,
    });
    setLoading(false);
    if (error) {
      const msg = error.message?.toLowerCase() || '';
      if (msg.includes('invalid') || msg.includes('credentials')) {
        Alert.alert('Sign In Failed', 'Incorrect email or password. Please try again.');
      } else if (msg.includes('email not confirmed')) {
        Alert.alert('Email Not Confirmed', 'Please verify your email before signing in.');
      } else if (msg.includes('rate limit') || msg.includes('too many')) {
        Alert.alert('Too Many Attempts', 'Please wait a few minutes and try again.');
      } else {
        Alert.alert('Error', error.message);
      }
    }
  };

  // ── Sign Up ──
  const signUp = async () => {
    setSignUpError('');
    if (!signUpName.trim()) { setSignUpError('Please enter your full name.'); return; }
    if (!signUpEmail.trim()) { setSignUpError('Please enter your email.'); return; }
    if (signUpPassword.length < 6) { setSignUpError('Password must be at least 6 characters.'); return; }
    if (signUpPassword !== signUpConfirm) { setSignUpError('Passwords do not match.'); return; }

    setSignUpLoading(true);
    const { error } = await supabase.auth.signUp({
      email: signUpEmail.trim().toLowerCase(),
      password: signUpPassword,
      options: {
        data: {
          name: signUpName.trim(),
          role: signUpRole,
        },
      },
    });
    setSignUpLoading(false);

    if (error) {
      if (error.message?.toLowerCase().includes('already registered')) {
        setSignUpError('This email is already registered. Please sign in.');
      } else {
        setSignUpError(error.message);
      }
    } else {
      setShowSignUp(false);
      setSignUpEmail(''); setSignUpPassword(''); setSignUpConfirm(''); setSignUpName(''); setSignUpRole('member');
      Alert.alert(
        '✅ Account Created!',
        'Please check your email to confirm your account, then sign in.',
        [{ text: 'OK' }]
      );
    }
  };

  // ── Send Password Reset ──
  const sendResetEmail = async () => {
    if (!resetEmail.trim()) {
      Alert.alert('Error', 'Please enter your email address.');
      return;
    }
    setResetLoading(true);
    const { error } = await supabase.auth.resetPasswordForEmail(resetEmail.trim().toLowerCase(), {
      redirectTo: 'https://app-wheat.vercel.app/reset-password',
    });
    setResetLoading(false);
    if (error) {
      Alert.alert('Error', error.message);
    } else {
      setResetSent(true);
    }
  };

  return (
    <SafeAreaView style={styles.safe}>
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : 'height'}
        style={{ flex: 1 }}
      >
        <ScrollView contentContainerStyle={styles.scroll} keyboardShouldPersistTaps="handled">

          {/* Language Selector */}
          <TouchableOpacity style={styles.langBtn} onPress={() => setShowLangPicker(true)}>
            <Text style={styles.langBtnTxt}>{currentLanguage.flag} {currentLanguage.native}</Text>
            <Text style={styles.langArrow}>▼</Text>
          </TouchableOpacity>

          {/* Logo / Brand */}
          <View style={styles.brand}>
            <View style={styles.logoCircle}>
              <Text style={styles.logoIcon}>₹</Text>
            </View>
            <Text style={styles.appName}>Digital Chit Fund</Text>
            <Text style={styles.appTagline}>Rotational Savings Platform</Text>
          </View>

          {/* Sign In Card */}
          <View style={styles.card}>
            <Text style={styles.cardTitle}>{t('signIn')}</Text>
            <Text style={styles.cardSubtitle}>Enter your credentials to access your account</Text>

            {/* Email */}
            <Text style={styles.label}>{t('email')}</Text>
            <View style={styles.inputWrap}>
              <Text style={styles.inputIcon}>📧</Text>
              <TextInput
                style={styles.input}
                placeholder="you@example.com"
                placeholderTextColor="#64748b"
                value={email}
                onChangeText={setEmail}
                autoCapitalize="none"
                keyboardType="email-address"
                autoCorrect={false}
              />
            </View>

            {/* Password */}
            <Text style={styles.label}>{t('password')}</Text>
            <View style={styles.inputWrap}>
              <Text style={styles.inputIcon}>🔒</Text>
              <TextInput
                style={[styles.input, { flex: 1 }]}
                placeholder="••••••••"
                placeholderTextColor="#64748b"
                value={password}
                onChangeText={setPassword}
                secureTextEntry={!showPwd}
                autoCapitalize="none"
              />
              <TouchableOpacity onPress={() => setShowPwd(v => !v)} style={styles.eyeBtn}>
                <Text style={styles.eyeIcon}>{showPwd ? '🙈' : '👁'}</Text>
              </TouchableOpacity>
            </View>

            {/* Forgot Password */}
            <TouchableOpacity style={styles.forgotWrap} onPress={() => { setResetSent(false); setShowReset(true); }}>
              <Text style={styles.forgotTxt}>{t('forgotPassword')}</Text>
            </TouchableOpacity>

            {/* Sign In Button */}
            <TouchableOpacity style={styles.signInBtn} onPress={signIn} disabled={loading}>
              {loading ? (
                <ActivityIndicator color="#fff" />
              ) : (
                <Text style={styles.signInBtnTxt}>{t('signIn')}</Text>
              )}
            </TouchableOpacity>

            {/* Divider */}
            <View style={styles.divider}>
              <View style={styles.dividerLine} />
              <Text style={styles.dividerTxt}>OR</Text>
              <View style={styles.dividerLine} />
            </View>

            {/* Sign Up Button */}
            <TouchableOpacity style={styles.signUpBtn} onPress={() => { setSignUpError(''); setShowSignUp(true); }}>
              <Text style={styles.signUpBtnTxt}>✨ Create New Account</Text>
            </TouchableOpacity>
          </View>

        </ScrollView>
      </KeyboardAvoidingView>

      {/* ── SIGN UP MODAL ── */}
      <Modal visible={showSignUp} transparent animationType="slide" onRequestClose={() => setShowSignUp(false)}>
        <KeyboardAvoidingView behavior={Platform.OS === 'ios' ? 'padding' : 'height'} style={{ flex: 1 }}>
          <View style={styles.modalOverlay}>
            <ScrollView style={styles.modalCard} keyboardShouldPersistTaps="handled" showsVerticalScrollIndicator={false}>
              <Text style={styles.modalTitle}>✨ Create Account</Text>
              <Text style={styles.modalText}>Register to join the Digital Chit Fund platform</Text>

              {/* Full Name */}
              <Text style={styles.label}>Full Name</Text>
              <View style={styles.inputWrap}>
                <Text style={styles.inputIcon}>👤</Text>
                <TextInput
                  style={styles.input}
                  placeholder="Your full name"
                  placeholderTextColor="#64748b"
                  value={signUpName}
                  onChangeText={setSignUpName}
                  autoCapitalize="words"
                />
              </View>

              {/* Email */}
              <Text style={styles.label}>Email</Text>
              <View style={styles.inputWrap}>
                <Text style={styles.inputIcon}>📧</Text>
                <TextInput
                  style={styles.input}
                  placeholder="you@example.com"
                  placeholderTextColor="#64748b"
                  value={signUpEmail}
                  onChangeText={setSignUpEmail}
                  autoCapitalize="none"
                  keyboardType="email-address"
                  autoCorrect={false}
                />
              </View>

              {/* Password */}
              <Text style={styles.label}>Password</Text>
              <View style={styles.inputWrap}>
                <Text style={styles.inputIcon}>🔒</Text>
                <TextInput
                  style={[styles.input, { flex: 1 }]}
                  placeholder="Min 6 characters"
                  placeholderTextColor="#64748b"
                  value={signUpPassword}
                  onChangeText={setSignUpPassword}
                  secureTextEntry={!showSignUpPwd}
                  autoCapitalize="none"
                />
                <TouchableOpacity onPress={() => setShowSignUpPwd(v => !v)} style={styles.eyeBtn}>
                  <Text style={styles.eyeIcon}>{showSignUpPwd ? '🙈' : '👁'}</Text>
                </TouchableOpacity>
              </View>

              {/* Confirm Password */}
              <Text style={styles.label}>Confirm Password</Text>
              <View style={styles.inputWrap}>
                <Text style={styles.inputIcon}>🔒</Text>
                <TextInput
                  style={styles.input}
                  placeholder="Re-enter password"
                  placeholderTextColor="#64748b"
                  value={signUpConfirm}
                  onChangeText={setSignUpConfirm}
                  secureTextEntry={!showSignUpPwd}
                  autoCapitalize="none"
                />
              </View>

              {/* Role Selector */}
              <Text style={styles.label}>Account Role</Text>
              <View style={styles.roleRow}>
                <TouchableOpacity
                  style={[styles.roleBtn, signUpRole === 'member' && styles.roleBtnActive]}
                  onPress={() => setSignUpRole('member')}
                >
                  <Text style={styles.roleIcon}>👤</Text>
                  <Text style={[styles.roleTxt, signUpRole === 'member' && styles.roleTxtActive]}>Member</Text>
                </TouchableOpacity>
                <TouchableOpacity
                  style={[styles.roleBtn, signUpRole === 'admin' && styles.roleBtnActive]}
                  onPress={() => setSignUpRole('admin')}
                >
                  <Text style={styles.roleIcon}>👑</Text>
                  <Text style={[styles.roleTxt, signUpRole === 'admin' && styles.roleTxtActive]}>Admin</Text>
                </TouchableOpacity>
              </View>

              {/* Error */}
              {!!signUpError && (
                <View style={styles.errorBox}>
                  <Text style={styles.errorTxt}>⚠️ {signUpError}</Text>
                </View>
              )}

              {/* Create Button */}
              <TouchableOpacity style={styles.signInBtn} onPress={signUp} disabled={signUpLoading}>
                {signUpLoading ? (
                  <ActivityIndicator color="#fff" />
                ) : (
                  <Text style={styles.signInBtnTxt}>Create Account</Text>
                )}
              </TouchableOpacity>

              <TouchableOpacity style={styles.cancelBtn} onPress={() => setShowSignUp(false)}>
                <Text style={styles.cancelTxt}>Already have an account? Sign In</Text>
              </TouchableOpacity>
            </ScrollView>
          </View>
        </KeyboardAvoidingView>
      </Modal>

      {/* ── FORGOT PASSWORD MODAL ── */}
      <Modal visible={showReset} transparent animationType="slide" onRequestClose={() => setShowReset(false)}>
        <View style={styles.modalOverlay}>
          <View style={styles.modalCard}>
            {resetSent ? (
              <>
                <Text style={styles.modalSuccessIcon}>✅</Text>
                <Text style={styles.modalTitle}>Email Sent!</Text>
                <Text style={styles.modalText}>
                  We've sent a reset link to{'\n'}<Text style={{ color: '#A78BFA' }}>{resetEmail}</Text>.{'\n\n'}
                  Check your inbox (and spam folder).
                </Text>
                <TouchableOpacity style={styles.signInBtn} onPress={() => setShowReset(false)}>
                  <Text style={styles.signInBtnTxt}>Done</Text>
                </TouchableOpacity>
              </>
            ) : (
              <>
                <Text style={styles.modalTitle}>{t('resetPassword')}</Text>
                <Text style={styles.modalText}>Enter your email and we'll send you a reset link.</Text>
                <View style={styles.inputWrap}>
                  <Text style={styles.inputIcon}>📧</Text>
                  <TextInput
                    style={styles.input}
                    placeholder="your@email.com"
                    placeholderTextColor="#64748b"
                    value={resetEmail}
                    onChangeText={setResetEmail}
                    autoCapitalize="none"
                    keyboardType="email-address"
                  />
                </View>
                <TouchableOpacity style={styles.signInBtn} onPress={sendResetEmail} disabled={resetLoading}>
                  {resetLoading ? <ActivityIndicator color="#fff" /> : <Text style={styles.signInBtnTxt}>Send Reset Link</Text>}
                </TouchableOpacity>
                <TouchableOpacity style={styles.cancelBtn} onPress={() => setShowReset(false)}>
                  <Text style={styles.cancelTxt}>Cancel</Text>
                </TouchableOpacity>
              </>
            )}
          </View>
        </View>
      </Modal>

      {/* ── LANGUAGE PICKER MODAL ── */}
      <Modal visible={showLangPicker} transparent animationType="fade" onRequestClose={() => setShowLangPicker(false)}>
        <TouchableOpacity style={styles.langOverlay} activeOpacity={1} onPress={() => setShowLangPicker(false)}>
          <View style={styles.langSheet}>
            <Text style={styles.langSheetTitle}>🌐 Select Language</Text>
            <FlatList
              data={LANGUAGES}
              keyExtractor={item => item.code}
              renderItem={({ item }) => (
                <TouchableOpacity
                  style={[styles.langItem, item.code === lang && styles.langItemActive]}
                  onPress={() => { setLang(item.code); setShowLangPicker(false); }}
                >
                  <Text style={styles.langItemFlag}>{item.flag}</Text>
                  <View style={{ flex: 1 }}>
                    <Text style={styles.langItemNative}>{item.native}</Text>
                    <Text style={styles.langItemName}>{item.name}</Text>
                  </View>
                  {item.code === lang && <Text style={styles.langCheck}>✓</Text>}
                </TouchableOpacity>
              )}
            />
          </View>
        </TouchableOpacity>
      </Modal>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flexGrow: 1, padding: 20, justifyContent: 'center' },
  langBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    alignSelf: 'flex-end',
    backgroundColor: '#1a1a2e',
    borderWidth: 1,
    borderColor: '#2d2d5e',
    borderRadius: 20,
    paddingHorizontal: 12,
    paddingVertical: 6,
    marginBottom: 20,
    gap: 6,
  },
  langBtnTxt: { color: '#e2e8f0', fontSize: 13 },
  langArrow: { color: '#64748b', fontSize: 10 },
  brand: { alignItems: 'center', marginBottom: 32 },
  logoCircle: {
    width: 72,
    height: 72,
    borderRadius: 36,
    backgroundColor: '#6C3EF6',
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 12,
    borderWidth: 3,
    borderColor: '#A78BFA',
    shadowColor: '#6C3EF6',
    shadowOpacity: 0.5,
    shadowRadius: 12,
    elevation: 8,
  },
  logoIcon: { color: '#fff', fontSize: 30, fontWeight: 'bold' },
  appName: { color: '#fff', fontSize: 26, fontWeight: 'bold', marginBottom: 4 },
  appTagline: { color: '#64748b', fontSize: 13 },
  card: {
    backgroundColor: '#1a1a2e',
    borderRadius: 20,
    padding: 24,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  cardTitle: { color: '#fff', fontSize: 22, fontWeight: 'bold', marginBottom: 6 },
  cardSubtitle: { color: '#64748b', fontSize: 13, marginBottom: 24, lineHeight: 18 },
  label: { color: '#a0aec0', fontSize: 13, fontWeight: '500', marginBottom: 6 },
  inputWrap: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: '#0f0f1a',
    borderWidth: 1,
    borderColor: '#2d2d5e',
    borderRadius: 10,
    paddingHorizontal: 12,
    marginBottom: 16,
  },
  inputIcon: { fontSize: 16, marginRight: 8 },
  input: { flex: 1, color: '#e2e8f0', paddingVertical: 14, fontSize: 15 },
  eyeBtn: { padding: 4 },
  eyeIcon: { fontSize: 16 },
  forgotWrap: { alignItems: 'flex-end', marginBottom: 20, marginTop: -6 },
  forgotTxt: { color: '#A78BFA', fontSize: 13, fontWeight: '500' },
  signInBtn: {
    backgroundColor: '#6C3EF6',
    borderRadius: 12,
    paddingVertical: 16,
    alignItems: 'center',
    marginBottom: 16,
  },
  signInBtnTxt: { color: '#fff', fontWeight: '700', fontSize: 16 },
  divider: { flexDirection: 'row', alignItems: 'center', marginBottom: 16 },
  dividerLine: { flex: 1, height: 1, backgroundColor: '#2d2d5e' },
  dividerTxt: { color: '#475569', fontSize: 12, marginHorizontal: 12 },
  signUpBtn: {
    borderWidth: 1.5,
    borderColor: '#A78BFA',
    borderRadius: 12,
    paddingVertical: 14,
    alignItems: 'center',
  },
  signUpBtnTxt: { color: '#A78BFA', fontWeight: '700', fontSize: 15 },
  // Modal styles
  modalOverlay: { flex: 1, backgroundColor: '#000000bb', justifyContent: 'flex-end' },
  modalCard: {
    backgroundColor: '#1a1a2e',
    borderTopLeftRadius: 24,
    borderTopRightRadius: 24,
    padding: 24,
    maxHeight: '92%',
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  modalSuccessIcon: { fontSize: 48, textAlign: 'center', marginBottom: 12 },
  modalTitle: { color: '#fff', fontSize: 20, fontWeight: 'bold', marginBottom: 6 },
  modalText: { color: '#94a3b8', fontSize: 14, lineHeight: 22, marginBottom: 20 },
  roleRow: { flexDirection: 'row', gap: 12, marginBottom: 20 },
  roleBtn: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
    paddingVertical: 14,
    borderRadius: 12,
    backgroundColor: '#0f0f1a',
    borderWidth: 1.5,
    borderColor: '#2d2d5e',
  },
  roleBtnActive: { borderColor: '#A78BFA', backgroundColor: '#6C3EF633' },
  roleIcon: { fontSize: 18 },
  roleTxt: { color: '#64748b', fontWeight: '600', fontSize: 15 },
  roleTxtActive: { color: '#A78BFA' },
  errorBox: {
    backgroundColor: '#3d1515',
    borderRadius: 10,
    padding: 12,
    marginBottom: 16,
    borderWidth: 1,
    borderColor: '#7f1d1d',
  },
  errorTxt: { color: '#f87171', fontSize: 13 },
  cancelBtn: { paddingVertical: 12, alignItems: 'center' },
  cancelTxt: { color: '#64748b', fontSize: 14 },
  // Language modal
  langOverlay: { flex: 1, backgroundColor: '#000000aa', justifyContent: 'flex-end' },
  langSheet: {
    backgroundColor: '#1a1a2e',
    borderTopLeftRadius: 20,
    borderTopRightRadius: 20,
    padding: 20,
    maxHeight: '75%',
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  langSheetTitle: { color: '#fff', fontSize: 17, fontWeight: 'bold', marginBottom: 14, textAlign: 'center' },
  langItem: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 12,
    paddingHorizontal: 12,
    borderRadius: 10,
    marginBottom: 4,
    gap: 12,
  },
  langItemActive: { backgroundColor: '#6C3EF633', borderWidth: 1, borderColor: '#6C3EF6' },
  langItemFlag: { fontSize: 22 },
  langItemNative: { color: '#e2e8f0', fontSize: 15, fontWeight: '500' },
  langItemName: { color: '#64748b', fontSize: 12 },
  langCheck: { color: '#A78BFA', fontSize: 18, fontWeight: 'bold' },
});
