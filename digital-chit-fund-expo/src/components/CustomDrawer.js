import React, { useState } from 'react';
import { View, Text, TouchableOpacity, StyleSheet, Modal, FlatList, Alert } from 'react-native';
import { DrawerContentScrollView, DrawerItemList } from '@react-navigation/drawer';
import { useAuth } from '../contexts/AuthContext';
import { useLanguage, LANGUAGES } from '../contexts/LanguageContext';

export default function CustomDrawer(props) {
  const { user, userRole, profile, signOut } = useAuth();
  const { t, lang, setLang, currentLanguage } = useLanguage();
  const [showLangPicker, setShowLangPicker] = useState(false);

  const name = profile?.name || user?.user_metadata?.name || user?.email?.split('@')[0] || 'User';
  const email = user?.email || '';
  const isAdmin = userRole === 'admin';

  const handleSignOut = () => {
    Alert.alert(t('signOut'), 'Are you sure you want to sign out?', [
      { text: 'Cancel', style: 'cancel' },
      { text: t('signOut'), style: 'destructive', onPress: signOut },
    ]);
  };

  return (
    <View style={styles.container}>
      {/* ── Header ── */}
      <View style={styles.header}>
        <View style={styles.avatarContainer}>
          <Text style={styles.avatarText}>{name.charAt(0).toUpperCase()}</Text>
        </View>
        <Text style={styles.userName}>{name}</Text>
        <Text style={styles.userEmail}>{email}</Text>
        {isAdmin && (
          <View style={styles.adminBadge}>
            <Text style={styles.adminBadgeText}>👑 Admin</Text>
          </View>
        )}
      </View>

      {/* ── Nav Items ── */}
      <DrawerContentScrollView {...props} contentContainerStyle={styles.navItems}>
        {[
          { label: t('dashboard') || 'Dashboard', route: 'Dashboard', icon: '🏠' },
          { label: t('myChits') || 'My Chits', route: 'MyChits', icon: '📋' },
          { label: t('payments') || 'Payments', route: 'Payments', icon: '💳' },
          { label: t('members') || 'Members', route: 'Members', icon: '👥' },
          { label: t('kyc') || 'KYC Upload', route: 'KYCUpload', icon: '📁' },
          { label: t('profile') || 'Profile', route: 'Profile', icon: '👤' },
          { label: t('createGroup') || 'Create Group', route: 'CreateGroup', icon: '🏗' },
        ]
          .filter(item => {
            // Admin-only screens
            if (item.route === 'Members' || item.route === 'CreateGroup') {
              return isAdmin;
            }
            return true;
          })
          .map(item => (
            <TouchableOpacity key={item.route} style={styles.navItem} onPress={() => props.navigation.navigate(item.route)}>
              <Text style={styles.navIcon}>{item.icon}</Text>
              <Text style={styles.navLabel}>{item.label}</Text>
            </TouchableOpacity>
          ))}
      </DrawerContentScrollView>

      {/* ── Language Selector ── */}
      <TouchableOpacity style={styles.langBtn} onPress={() => setShowLangPicker(true)}>
        <Text style={styles.langBtnIcon}>🌐</Text>
        <Text style={styles.langBtnTxt}>{currentLanguage.flag} {currentLanguage.native}</Text>
        <Text style={styles.langArrow}>▼</Text>
      </TouchableOpacity>

      {/* ── Sign Out ── */}
      <TouchableOpacity style={styles.signOutBtn} onPress={handleSignOut}>
        <Text style={styles.signOutText}>🚪  {t('signOut')}</Text>
      </TouchableOpacity>

      {/* ── Language Picker Modal ── */}
      <Modal visible={showLangPicker} transparent animationType="slide" onRequestClose={() => setShowLangPicker(false)}>
        <TouchableOpacity style={styles.modalOverlay} activeOpacity={1} onPress={() => setShowLangPicker(false)}>
          <View style={styles.langSheet}>
            <Text style={styles.langSheetTitle}>🌐 {t('language')}</Text>
            <FlatList
              data={LANGUAGES}
              keyExtractor={item => item.code}
              renderItem={({ item }) => (
                <TouchableOpacity
                  style={[styles.langItem, item.code === lang && styles.langItemActive]}
                  onPress={() => { setLang(item.code); setShowLangPicker(false); }}
                >
                  <Text style={styles.langFlag}>{item.flag}</Text>
                  <View style={{ flex: 1 }}>
                    <Text style={styles.langNative}>{item.native}</Text>
                    <Text style={styles.langName}>{item.name}</Text>
                  </View>
                  {item.code === lang && <Text style={styles.langCheck}>✓</Text>}
                </TouchableOpacity>
              )}
            />
          </View>
        </TouchableOpacity>
      </Modal>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#1a1a2e' },
  header: {
    paddingTop: 60,
    paddingBottom: 20,
    paddingHorizontal: 20,
    backgroundColor: '#16213e',
    borderBottomWidth: 1,
    borderBottomColor: '#2d2d5e',
    alignItems: 'center',
  },
  avatarContainer: {
    width: 65,
    height: 65,
    borderRadius: 33,
    backgroundColor: '#6C3EF6',
    justifyContent: 'center',
    alignItems: 'center',
    marginBottom: 10,
    borderWidth: 2,
    borderColor: '#A78BFA',
  },
  avatarText: { color: '#fff', fontSize: 26, fontWeight: 'bold' },
  userName: { color: '#fff', fontSize: 17, fontWeight: 'bold', marginBottom: 3 },
  userEmail: { color: '#94a3b8', fontSize: 12, marginBottom: 8 },
  adminBadge: {
    backgroundColor: '#7C3AED33',
    paddingHorizontal: 12,
    paddingVertical: 3,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: '#7C3AED',
  },
  adminBadgeText: { color: '#A78BFA', fontSize: 12, fontWeight: '600' },
  navItems: { paddingTop: 8 },
  langBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    marginHorizontal: 16,
    marginBottom: 8,
    padding: 12,
    borderRadius: 10,
    backgroundColor: '#16213e',
    borderWidth: 1,
    borderColor: '#2d2d5e',
    gap: 8,
  },
  langBtnIcon: { fontSize: 16 },
  langBtnTxt: { flex: 1, color: '#e2e8f0', fontSize: 14 },
  langArrow: { color: '#64748b', fontSize: 11 },
  signOutBtn: {
    margin: 16,
    marginTop: 0,
    padding: 14,
    borderRadius: 10,
    backgroundColor: '#2d1a1a',
    borderWidth: 1,
    borderColor: '#7f1d1d',
    alignItems: 'center',
  },
  signOutText: { color: '#f87171', fontWeight: '600', fontSize: 15 },
  modalOverlay: { flex: 1, backgroundColor: '#000000aa', justifyContent: 'flex-end' },
  langSheet: {
    backgroundColor: '#1a1a2e',
    borderTopLeftRadius: 20,
    borderTopRightRadius: 20,
    padding: 20,
    maxHeight: '70%',
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  langSheetTitle: { color: '#fff', fontSize: 17, fontWeight: 'bold', marginBottom: 14, textAlign: 'center' },
  langItem: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 11,
    paddingHorizontal: 12,
    borderRadius: 10,
    marginBottom: 3,
    gap: 12,
  },
  langItemActive: { backgroundColor: '#6C3EF633', borderWidth: 1, borderColor: '#6C3EF6' },
  langFlag: { fontSize: 22 },
  langNative: { color: '#e2e8f0', fontSize: 15, fontWeight: '500' },
  langName: { color: '#64748b', fontSize: 12 },
  langCheck: { color: '#A78BFA', fontSize: 18, fontWeight: 'bold' },
});
