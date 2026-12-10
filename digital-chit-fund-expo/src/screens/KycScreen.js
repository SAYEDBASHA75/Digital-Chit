import React, { useState, useEffect } from 'react';
import {
  View, Text, ScrollView, StyleSheet, TouchableOpacity,
  Alert, ActivityIndicator, Modal, Image, FlatList,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as ImagePicker from 'expo-image-picker';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';

const DOC_TYPES = [
  { key: 'aadhaar', label: '🪪 Aadhaar Card' },
  { key: 'pan', label: '💳 PAN Card' },
  { key: 'photo', label: '📸 Passport Photo' },
  { key: 'bank', label: '🏦 Bank Statement' },
];

export default function KycScreen() {
  const { accessToken, user, userRole } = useAuth();
  const isAdmin = userRole === 'admin';
  const userId = user?.id;

  // For member: own docs + admin docs only
  // For admin: can select any member to view
  const [ownDocs, setOwnDocs] = useState({});
  const [adminDocs, setAdminDocs] = useState({});
  const [memberList, setMemberList] = useState([]);
  const [selectedMember, setSelectedMember] = useState(null);
  const [selectedMemberDocs, setSelectedMemberDocs] = useState({});
  const [loading, setLoading] = useState(true);
  const [uploading, setUploading] = useState(null);
  const [showMemberPicker, setShowMemberPicker] = useState(false);

  // Load own docs
  const fetchOwnDocs = async () => {
    if (!accessToken || !userId) return;
    try {
      const res = await fetch(`${API_BASE}/members/${userId}/documents`, { headers: apiHeaders(accessToken) });
      if (res.ok) {
        const data = await res.json();
        const map = {};
        (data.documents || []).forEach(d => { map[d.docType || d.doc_type] = d; });
        setOwnDocs(map);
      }
    } catch (e) { console.error(e); }
  };

  // Load admin's docs (members can see this)
  const fetchAdminDocs = async () => {
    if (!accessToken) return;
    try {
      // Search for admin users
      const res = await fetch(`${API_BASE}/users/search?q=`, { headers: apiHeaders(accessToken) });
      if (res.ok) {
        const data = await res.json();
        const users = data.users || data || [];
        const admins = users.filter(u => u.role === 'admin');
        if (admins.length > 0) {
          const adminId = admins[0].id;
          const docRes = await fetch(`${API_BASE}/members/${adminId}/documents`, { headers: apiHeaders(accessToken) });
          if (docRes.ok) {
            const docData = await docRes.json();
            const map = {};
            (docData.documents || []).forEach(d => { map[d.docType || d.doc_type] = d; });
            setAdminDocs(map);
          }
        }
        // For admin: also fetch all members
        if (isAdmin) setMemberList(users);
      }
    } catch (e) { console.error(e); }
    finally { setLoading(false); }
  };

  // Admin: fetch selected member's docs
  const fetchMemberDocs = async (memberId) => {
    if (!accessToken || !memberId) return;
    try {
      const res = await fetch(`${API_BASE}/members/${memberId}/documents`, { headers: apiHeaders(accessToken) });
      if (res.ok) {
        const data = await res.json();
        const map = {};
        (data.documents || []).forEach(d => { map[d.docType || d.doc_type] = d; });
        setSelectedMemberDocs(map);
      }
    } catch (e) { console.error(e); }
  };

  useEffect(() => {
    fetchOwnDocs();
    fetchAdminDocs();
  }, [accessToken, userId]);

  const handleSelectMember = (member) => {
    setSelectedMember(member);
    setShowMemberPicker(false);
    fetchMemberDocs(member.id);
  };

  const handleUpload = async (docType, targetUserId) => {
    const { status } = await ImagePicker.requestMediaLibraryPermissionsAsync();
    if (status !== 'granted') {
      Alert.alert('Permission needed', 'Please allow access to your photo library.');
      return;
    }
    const result = await ImagePicker.launchImageLibraryAsync({
      mediaTypes: ['images'],
      allowsEditing: true,
      quality: 0.8,
    });
    if (result.canceled) return;

    setUploading(docType);
    const uri = result.assets[0].uri;
    const filename = uri.split('/').pop();
    const formData = new FormData();
    formData.append('file', { uri, name: filename, type: 'image/jpeg' });
    formData.append('docType', docType);

    try {
      const res = await fetch(`${API_BASE}/members/${targetUserId}/documents`, {
        method: 'POST',
        headers: { 'Authorization': `Bearer ${accessToken}`, 'Content-Type': 'multipart/form-data' },
        body: formData,
      });
      if (res.ok) {
        Alert.alert('✅ Uploaded', `${docType} uploaded successfully!`);
        if (targetUserId === userId) fetchOwnDocs();
        else fetchMemberDocs(targetUserId);
      } else {
        const d = await res.json();
        Alert.alert('Error', d.error || 'Upload failed.');
      }
    } catch (e) {
      Alert.alert('Error', 'Network error during upload.');
    } finally {
      setUploading(null);
    }
  };

  if (loading) return (
    <View style={styles.centered}><ActivityIndicator color="#6C3EF6" size="large" /></View>
  );

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView style={styles.scroll}>
        {/* ── SECTION: MY OWN KYC ── */}
        <Text style={styles.sectionTitle}>📋 My KYC Documents</Text>
        <View style={styles.infoBox}>
          <Text style={styles.infoText}>🔒 Your documents are secure. Only authorized admins can access them.</Text>
        </View>
        <DocGrid docs={ownDocs} onUpload={(dt) => handleUpload(dt, userId)} uploading={uploading} editable={true} />

        {/* ── SECTION: ADMIN KYC (Members can see this) ── */}
        {!isAdmin && (
          <>
            <Text style={styles.sectionTitle}>👑 Admin KYC Documents</Text>
            <View style={styles.infoBox}>
              <Text style={styles.infoText}>ℹ️ Admin's identity documents are visible to all members for transparency.</Text>
            </View>
            <DocGrid docs={adminDocs} onUpload={null} uploading={null} editable={false} />
          </>
        )}

        {/* ── SECTION: VIEW ANY MEMBER's KYC (Admin only) ── */}
        {isAdmin && (
          <>
            <Text style={styles.sectionTitle}>👥 View Member KYC</Text>
            <View style={styles.infoBox}>
              <Text style={styles.infoText}>👑 As admin, you can view and upload KYC documents for any member.</Text>
            </View>
            <TouchableOpacity style={styles.selectMemberBtn} onPress={() => setShowMemberPicker(true)}>
              <Text style={styles.selectMemberTxt}>
                {selectedMember
                  ? `👤 ${selectedMember.name || selectedMember.email}`
                  : '🔍 Select a Member'}
              </Text>
              <Text style={styles.selectMemberArrow}>▼</Text>
            </TouchableOpacity>

            {selectedMember && (
              <>
                <Text style={styles.memberSubheading}>
                  KYC documents for: {selectedMember.name || selectedMember.email}
                </Text>
                <DocGrid
                  docs={selectedMemberDocs}
                  onUpload={(dt) => handleUpload(dt, selectedMember.id)}
                  uploading={uploading}
                  editable={true}
                />
              </>
            )}
          </>
        )}
      </ScrollView>

      {/* Member Picker Modal (Admin) */}
      <Modal visible={showMemberPicker} transparent animationType="slide" onRequestClose={() => setShowMemberPicker(false)}>
        <TouchableOpacity style={styles.modalOverlay} activeOpacity={1} onPress={() => setShowMemberPicker(false)}>
          <View style={styles.sheet}>
            <Text style={styles.sheetTitle}>Select a Member</Text>
            <FlatList
              data={memberList}
              keyExtractor={item => item.id}
              renderItem={({ item }) => (
                <TouchableOpacity style={styles.memberRow} onPress={() => handleSelectMember(item)}>
                  <View style={styles.memberAvatar}>
                    <Text style={styles.avatarTxt}>
                      {(item.name || item.email || 'U').charAt(0).toUpperCase()}
                    </Text>
                  </View>
                  <View style={{ flex: 1 }}>
                    <Text style={styles.memberName}>{item.name || item.email?.split('@')[0]}</Text>
                    <Text style={styles.memberEmail}>{item.email}</Text>
                  </View>
                  {item.role === 'admin' && <Text style={styles.adminTag}>👑</Text>}
                </TouchableOpacity>
              )}
            />
          </View>
        </TouchableOpacity>
      </Modal>
    </SafeAreaView>
  );
}

function DocGrid({ docs, onUpload, uploading, editable }) {
  return (
    <View style={styles.docGrid}>
      {DOC_TYPES.map(({ key, label }) => {
        const doc = docs[key];
        const isUploading = uploading === key;
        return (
          <View key={key} style={styles.docCard}>
            <Text style={styles.docLabel}>{label}</Text>
            {doc ? (
              <View style={styles.uploadedBadge}>
                <Text style={styles.uploadedTxt}>✅ Uploaded</Text>
              </View>
            ) : (
              <Text style={styles.pendingTxt}>⏳ Pending</Text>
            )}
            {editable && onUpload && (
              <TouchableOpacity
                style={[styles.uploadBtn, doc && styles.uploadBtnReplace]}
                onPress={() => onUpload(key)}
                disabled={isUploading}
              >
                {isUploading ? (
                  <ActivityIndicator color="#fff" size="small" />
                ) : (
                  <Text style={styles.uploadBtnTxt}>{doc ? '🔄 Replace' : '📤 Upload'}</Text>
                )}
              </TouchableOpacity>
            )}
          </View>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  centered: { flex: 1, justifyContent: 'center', alignItems: 'center', backgroundColor: '#0f0f1a' },
  sectionTitle: { color: '#fff', fontSize: 16, fontWeight: 'bold', padding: 16, paddingBottom: 8 },
  infoBox: {
    backgroundColor: '#1e3a5f',
    marginHorizontal: 16,
    marginBottom: 14,
    borderRadius: 10,
    padding: 12,
    borderWidth: 1,
    borderColor: '#1d4ed8',
  },
  infoText: { color: '#93c5fd', fontSize: 13, lineHeight: 20 },
  docGrid: { paddingHorizontal: 16 },
  docCard: {
    backgroundColor: '#1a1a2e',
    borderRadius: 12,
    padding: 16,
    marginBottom: 10,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  docLabel: { color: '#e2e8f0', fontSize: 15, fontWeight: '600', marginBottom: 8 },
  uploadedBadge: { alignSelf: 'flex-start', backgroundColor: '#10b98122', paddingHorizontal: 10, paddingVertical: 4, borderRadius: 8, marginBottom: 10 },
  uploadedTxt: { color: '#10b981', fontSize: 12, fontWeight: '600' },
  pendingTxt: { color: '#f59e0b', fontSize: 12, marginBottom: 10 },
  uploadBtn: { backgroundColor: '#6C3EF6', borderRadius: 8, paddingHorizontal: 16, paddingVertical: 10, alignItems: 'center', alignSelf: 'flex-start' },
  uploadBtnReplace: { backgroundColor: '#374151' },
  uploadBtnTxt: { color: '#fff', fontWeight: '600', fontSize: 13 },
  selectMemberBtn: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    borderRadius: 10,
    padding: 14,
    borderWidth: 1,
    borderColor: '#6C3EF6',
    marginBottom: 14,
  },
  selectMemberTxt: { color: '#e2e8f0', fontSize: 14 },
  selectMemberArrow: { color: '#64748b', fontSize: 12 },
  memberSubheading: { color: '#A78BFA', fontSize: 13, paddingHorizontal: 16, marginBottom: 10, fontStyle: 'italic' },
  modalOverlay: { flex: 1, backgroundColor: '#000000aa', justifyContent: 'flex-end' },
  sheet: {
    backgroundColor: '#1a1a2e',
    borderTopLeftRadius: 20,
    borderTopRightRadius: 20,
    padding: 20,
    maxHeight: '65%',
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  sheetTitle: { color: '#fff', fontSize: 17, fontWeight: 'bold', marginBottom: 14 },
  memberRow: { flexDirection: 'row', alignItems: 'center', paddingVertical: 10, borderBottomWidth: 1, borderBottomColor: '#2d2d5e', gap: 12 },
  memberAvatar: { width: 40, height: 40, borderRadius: 20, backgroundColor: '#6C3EF6', justifyContent: 'center', alignItems: 'center' },
  avatarTxt: { color: '#fff', fontWeight: 'bold', fontSize: 16 },
  memberName: { color: '#e2e8f0', fontWeight: '600', fontSize: 14 },
  memberEmail: { color: '#64748b', fontSize: 12 },
  adminTag: { fontSize: 18 },
});
