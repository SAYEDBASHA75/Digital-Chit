import React, { useState } from 'react';
import { View, Text, ScrollView, StyleSheet, TextInput, TouchableOpacity, Alert, ActivityIndicator } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';
import { supabase } from '../lib/supabase';

export default function ProfileScreen() {
  const { user, userRole, profile, signOut } = useAuth();
  const [currentPwd, setCurrentPwd] = useState('');
  const [newPwd, setNewPwd] = useState('');
  const [confirmPwd, setConfirmPwd] = useState('');
  const [loading, setLoading] = useState(false);
  const [showPwd, setShowPwd] = useState(false);

  const name = profile?.name || user?.user_metadata?.name || user?.email?.split('@')[0] || 'User';
  const email = user?.email || '';
  const isAdmin = userRole === 'admin';

  const handleChangePassword = async () => {
    if (!newPwd || newPwd.length < 6) {
      Alert.alert('Error', 'New password must be at least 6 characters.');
      return;
    }
    if (newPwd !== confirmPwd) {
      Alert.alert('Error', 'Passwords do not match.');
      return;
    }
    setLoading(true);
    try {
      const { error } = await supabase.auth.updateUser({ password: newPwd });
      if (error) {
        Alert.alert('Error', error.message);
      } else {
        Alert.alert('✅ Success', 'Password changed successfully!');
        setCurrentPwd(''); setNewPwd(''); setConfirmPwd('');
      }
    } catch (e) {
      Alert.alert('Error', 'Failed to change password.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView style={styles.scroll} keyboardShouldPersistTaps="handled">
        {/* Profile Card */}
        <View style={styles.profileCard}>
          <View style={styles.avatarCircle}>
            <Text style={styles.avatarTxt}>{name.charAt(0).toUpperCase()}</Text>
          </View>
          <Text style={styles.name}>{name}</Text>
          <Text style={styles.email}>{email}</Text>
          <View style={[styles.roleBadge, { backgroundColor: isAdmin ? '#7C3AED33' : '#0ea5e933' }]}>
            <Text style={[styles.roleTxt, { color: isAdmin ? '#A78BFA' : '#38bdf8' }]}>
              {isAdmin ? '👑 Admin' : '👤 Member'}
            </Text>
          </View>
        </View>

        {/* Account Info */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>Account Information</Text>
          <InfoRow label="Full Name" value={name} />
          <InfoRow label="Email" value={email} />
          <InfoRow label="Role" value={isAdmin ? 'Admin' : 'Member'} />
          <InfoRow label="User ID" value={user?.id?.substring(0, 12) + '...'} />
        </View>

        {/* Change Password */}
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>Change Password</Text>
          <TextInput
            style={styles.input}
            placeholder="New Password"
            placeholderTextColor="#64748b"
            value={newPwd}
            onChangeText={setNewPwd}
            secureTextEntry={!showPwd}
          />
          <TextInput
            style={styles.input}
            placeholder="Confirm New Password"
            placeholderTextColor="#64748b"
            value={confirmPwd}
            onChangeText={setConfirmPwd}
            secureTextEntry={!showPwd}
          />
          <TouchableOpacity style={styles.showPwdBtn} onPress={() => setShowPwd(v => !v)}>
            <Text style={styles.showPwdTxt}>{showPwd ? '🙈 Hide Password' : '👁 Show Password'}</Text>
          </TouchableOpacity>
          <TouchableOpacity style={styles.changeBtn} onPress={handleChangePassword} disabled={loading}>
            {loading ? <ActivityIndicator color="#fff" /> : <Text style={styles.changeBtnTxt}>🔐 Change Password</Text>}
          </TouchableOpacity>
        </View>

        {/* Sign Out */}
        <TouchableOpacity style={styles.signOutBtn} onPress={() => {
          Alert.alert('Sign Out', 'Are you sure?', [
            { text: 'Cancel', style: 'cancel' },
            { text: 'Sign Out', style: 'destructive', onPress: signOut },
          ]);
        }}>
          <Text style={styles.signOutTxt}>🚪 Sign Out</Text>
        </TouchableOpacity>
      </ScrollView>
    </SafeAreaView>
  );
}

function InfoRow({ label, value }) {
  return (
    <View style={styles.infoRow}>
      <Text style={styles.infoLabel}>{label}</Text>
      <Text style={styles.infoValue}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  profileCard: {
    backgroundColor: '#16213e',
    paddingVertical: 32,
    paddingHorizontal: 16,
    alignItems: 'center',
    borderBottomWidth: 1,
    borderBottomColor: '#2d2d5e',
    marginBottom: 16,
  },
  avatarCircle: {
    width: 80,
    height: 80,
    borderRadius: 40,
    backgroundColor: '#6C3EF6',
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 12,
    borderWidth: 3,
    borderColor: '#A78BFA',
  },
  avatarTxt: { color: '#fff', fontSize: 32, fontWeight: 'bold' },
  name: { color: '#fff', fontSize: 20, fontWeight: 'bold', marginBottom: 4 },
  email: { color: '#94a3b8', fontSize: 13, marginBottom: 10 },
  roleBadge: { paddingHorizontal: 14, paddingVertical: 5, borderRadius: 12 },
  roleTxt: { fontSize: 13, fontWeight: '600' },
  section: {
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 16,
    borderRadius: 14,
    padding: 16,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  sectionTitle: { color: '#A78BFA', fontSize: 14, fontWeight: '700', marginBottom: 14, textTransform: 'uppercase', letterSpacing: 0.5 },
  infoRow: { flexDirection: 'row', justifyContent: 'space-between', paddingVertical: 10, borderBottomWidth: 1, borderBottomColor: '#2d2d5e' },
  infoLabel: { color: '#64748b', fontSize: 13 },
  infoValue: { color: '#e2e8f0', fontSize: 13, fontWeight: '500', maxWidth: '60%', textAlign: 'right' },
  input: {
    backgroundColor: '#0f0f1a',
    borderWidth: 1,
    borderColor: '#2d2d5e',
    borderRadius: 10,
    paddingHorizontal: 14,
    paddingVertical: 12,
    color: '#e2e8f0',
    fontSize: 14,
    marginBottom: 12,
  },
  showPwdBtn: { alignItems: 'flex-end', marginBottom: 12 },
  showPwdTxt: { color: '#64748b', fontSize: 12 },
  changeBtn: {
    backgroundColor: '#6C3EF6',
    borderRadius: 10,
    paddingVertical: 14,
    alignItems: 'center',
  },
  changeBtnTxt: { color: '#fff', fontWeight: '700', fontSize: 15 },
  signOutBtn: {
    margin: 16,
    backgroundColor: '#2d1a1a',
    borderWidth: 1,
    borderColor: '#7f1d1d',
    borderRadius: 12,
    paddingVertical: 16,
    alignItems: 'center',
    marginBottom: 30,
  },
  signOutTxt: { color: '#f87171', fontWeight: '700', fontSize: 15 },
});
