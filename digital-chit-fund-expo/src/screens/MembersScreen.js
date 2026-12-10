import React, { useState, useEffect, useCallback } from 'react';
import { View, Text, ScrollView, StyleSheet, RefreshControl, ActivityIndicator, TextInput, TouchableOpacity, Alert } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';

export default function MembersScreen() {
  const { accessToken, userRole } = useAuth();
  const [members, setMembers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [search, setSearch] = useState('');
  const isAdmin = userRole === 'admin';

  const fetchMembers = useCallback(async () => {
    if (!accessToken) return;
    try {
      const url = search.trim()
        ? `${API_BASE}/users/search?q=${encodeURIComponent(search.trim())}`
        : `${API_BASE}/users/search?q=`;
      const res = await fetch(url, { headers: apiHeaders(accessToken) });
      if (res.ok) {
        const data = await res.json();
        setMembers(data.users || data || []);
      }
    } catch (e) { console.error(e); }
    finally { setLoading(false); setRefreshing(false); }
  }, [accessToken, search]);

  useEffect(() => {
    const timer = setTimeout(() => fetchMembers(), 400);
    return () => clearTimeout(timer);
  }, [fetchMembers]);

  const onRefresh = () => { setRefreshing(true); fetchMembers(); };

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView
        style={styles.scroll}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor="#A78BFA" />}
      >
        <Text style={styles.heading}>Members</Text>

        <View style={styles.searchBox}>
          <Text style={styles.searchIcon}>🔍</Text>
          <TextInput
            style={styles.searchInput}
            placeholder="Search members by name or email..."
            placeholderTextColor="#64748b"
            value={search}
            onChangeText={setSearch}
          />
        </View>

        {loading ? (
          <ActivityIndicator color="#6C3EF6" size="large" style={{ marginTop: 40 }} />
        ) : members.length === 0 ? (
          <View style={styles.empty}>
            <Text style={styles.emptyIcon}>👥</Text>
            <Text style={styles.emptyTitle}>No Members Found</Text>
            <Text style={styles.emptyText}>
              {search ? `No results for "${search}"` : 'No members in the system yet.'}
            </Text>
          </View>
        ) : (
          members.map((member, i) => (
            <MemberCard key={member.id || i} member={member} isAdmin={isAdmin} />
          ))
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

function MemberCard({ member, isAdmin }) {
  const name = member.name || member.user_metadata?.name || member.email?.split('@')[0] || 'User';
  const initial = name.charAt(0).toUpperCase();
  const isAdminUser = member.role === 'admin';

  return (
    <View style={styles.card}>
      <View style={styles.avatarCircle}>
        <Text style={styles.avatarTxt}>{initial}</Text>
      </View>
      <View style={styles.memberInfo}>
        <View style={styles.nameRow}>
          <Text style={styles.memberName}>{name}</Text>
          {isAdminUser && (
            <View style={styles.adminBadge}>
              <Text style={styles.adminBadgeTxt}>👑 Admin</Text>
            </View>
          )}
        </View>
        <Text style={styles.memberEmail}>{member.email}</Text>
        {member.phone && <Text style={styles.memberPhone}>📱 {member.phone}</Text>}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  heading: { color: '#fff', fontSize: 20, fontWeight: 'bold', padding: 16, paddingBottom: 8 },
  searchBox: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 14,
    borderRadius: 10,
    borderWidth: 1,
    borderColor: '#2d2d5e',
    paddingHorizontal: 12,
  },
  searchIcon: { fontSize: 16, marginRight: 8 },
  searchInput: { flex: 1, color: '#e2e8f0', paddingVertical: 12, fontSize: 14 },
  empty: { alignItems: 'center', paddingVertical: 60, paddingHorizontal: 30 },
  emptyIcon: { fontSize: 50, marginBottom: 12 },
  emptyTitle: { color: '#fff', fontSize: 18, fontWeight: 'bold', marginBottom: 8 },
  emptyText: { color: '#64748b', textAlign: 'center' },
  card: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 10,
    borderRadius: 12,
    padding: 14,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  avatarCircle: {
    width: 46,
    height: 46,
    borderRadius: 23,
    backgroundColor: '#6C3EF6',
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 12,
  },
  avatarTxt: { color: '#fff', fontSize: 18, fontWeight: 'bold' },
  memberInfo: { flex: 1 },
  nameRow: { flexDirection: 'row', alignItems: 'center', gap: 8, marginBottom: 3 },
  memberName: { color: '#fff', fontSize: 15, fontWeight: '600' },
  adminBadge: {
    backgroundColor: '#7C3AED33',
    paddingHorizontal: 7,
    paddingVertical: 2,
    borderRadius: 6,
    borderWidth: 1,
    borderColor: '#7C3AED',
  },
  adminBadgeTxt: { color: '#A78BFA', fontSize: 10, fontWeight: '600' },
  memberEmail: { color: '#64748b', fontSize: 12, marginBottom: 2 },
  memberPhone: { color: '#94a3b8', fontSize: 12 },
});
