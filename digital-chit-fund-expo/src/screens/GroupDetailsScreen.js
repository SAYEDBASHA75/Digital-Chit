import React, { useState, useEffect, useCallback } from 'react';
import { View, Text, ScrollView, StyleSheet, RefreshControl, ActivityIndicator, TouchableOpacity, Alert, Linking } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';

export default function GroupDetailsScreen({ route }) {
  const { accessToken, userRole } = useAuth();
  const { groupId, groupName } = route.params;
  const [group, setGroup] = useState(null);
  const [members, setMembers] = useState([]);
  const [payments, setPayments] = useState([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const isAdmin = userRole === 'admin';

  const fetchData = useCallback(async () => {
    if (!accessToken || !groupId) return;
    try {
      const [membRes, payRes] = await Promise.all([
        fetch(`${API_BASE}/groups/${groupId}/members`, { headers: apiHeaders(accessToken) }),
        fetch(`${API_BASE}/admin/group-payments?groupId=${groupId}&month=all`, { headers: apiHeaders(accessToken) }),
      ]);
      if (membRes.ok) {
        const d = await membRes.json();
        setMembers(d.members || []);
        if (d.group) setGroup(d.group);
      }
      if (payRes.ok) {
        const d = await payRes.json();
        setPayments(d.payments || d || []);
      }
    } catch (e) { console.error(e); }
    finally { setLoading(false); setRefreshing(false); }
  }, [accessToken, groupId]);

  useEffect(() => { fetchData(); }, [fetchData]);
  const onRefresh = () => { setRefreshing(true); fetchData(); };

  const verifyPayment = async (paymentId) => {
    try {
      const res = await fetch(`${API_BASE}/admin/verify-payment`, {
        method: 'POST',
        headers: apiHeaders(accessToken),
        body: JSON.stringify({ paymentId }),
      });
      if (res.ok) {
        Alert.alert('✅', 'Payment verified!');
        fetchData();
      }
    } catch (e) { Alert.alert('Error', 'Failed to verify.'); }
  };

  if (loading) return (
    <View style={styles.centered}><ActivityIndicator color="#6C3EF6" size="large" /></View>
  );

  const progress = group?.duration > 0 ? Math.round(((group?.currentMonth || 0) / group.duration) * 100) : 0;

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView
        style={styles.scroll}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor="#A78BFA" />}
      >
        {/* Group Summary */}
        <View style={styles.summaryCard}>
          <Text style={styles.groupTitle}>{groupName}</Text>
          <View style={styles.statsGrid}>
            <Stat label="Monthly" value={`₹${(group?.monthlyContribution || 0).toLocaleString()}`} />
            <Stat label="Total Pool" value={`₹${(group?.totalAmount || 0).toLocaleString()}`} />
            <Stat label="Members" value={group?.totalMembers || members.length} />
            <Stat label="Month" value={`${group?.currentMonth || 0}/${group?.duration || '-'}`} />
          </View>
          <View style={styles.progressRow}>
            <View style={styles.progressTrack}>
              <View style={[styles.progressFill, { width: `${progress}%` }]} />
            </View>
            <Text style={styles.progressTxt}>{progress}%</Text>
          </View>
          {group?.nextBidDate && (
            <Text style={styles.bidDate}>📅 Next Bid: {group.nextBidDate?.split('T')[0]}</Text>
          )}
        </View>

        {/* Members Section */}
        <Text style={styles.sectionTitle}>👥 Members ({members.length})</Text>
        {members.map((m, i) => {
          const name = m.name || m.email?.split('@')[0];
          return (
            <View key={m.id || i} style={styles.memberRow}>
              <View style={styles.memberAvatar}><Text style={styles.avatarTxt}>{name?.charAt(0).toUpperCase()}</Text></View>
              <View style={{ flex: 1 }}>
                <Text style={styles.memberName}>{name}</Text>
                <Text style={styles.memberEmail}>{m.email}</Text>
              </View>
              {m.hasWon && <Text style={styles.wonBadge}>🏆 Won</Text>}
            </View>
          );
        })}

        {/* Payments Section (admin only) */}
        {isAdmin && (
          <>
            <Text style={styles.sectionTitle}>💳 Payment Records</Text>
            {payments.length === 0 ? (
              <Text style={styles.noData}>No payment records yet.</Text>
            ) : (
              payments.map((p, i) => {
                const statusColor = p.status === 'verified' || p.status === 'completed' ? '#10b981'
                  : p.status === 'pending' ? '#f59e0b' : '#ef4444';
                return (
                  <View key={p.id || i} style={styles.payRow}>
                    <View style={{ flex: 1 }}>
                      <Text style={styles.payName}>{p.memberName || p.member_name || 'Member'}</Text>
                      <Text style={styles.payMeta}>Month {p.month} • ₹{(p.amount || 0).toLocaleString()}</Text>
                    </View>
                    <View style={{ alignItems: 'flex-end' }}>
                      <Text style={[styles.payStatus, { color: statusColor }]}>{(p.status || 'pending').toUpperCase()}</Text>
                      {isAdmin && p.status === 'pending' && (
                        <TouchableOpacity style={styles.verifyBtn} onPress={() => verifyPayment(p.id)}>
                          <Text style={styles.verifyTxt}>Verify</Text>
                        </TouchableOpacity>
                      )}
                    </View>
                  </View>
                );
              })
            )}
          </>
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

function Stat({ label, value }) {
  return (
    <View style={styles.statItem}>
      <Text style={styles.statValue}>{value}</Text>
      <Text style={styles.statLabel}>{label}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  centered: { flex: 1, justifyContent: 'center', alignItems: 'center', backgroundColor: '#0f0f1a' },
  summaryCard: {
    backgroundColor: '#1a1a2e',
    margin: 16,
    borderRadius: 14,
    padding: 16,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  groupTitle: { color: '#fff', fontSize: 18, fontWeight: 'bold', marginBottom: 14 },
  statsGrid: { flexDirection: 'row', flexWrap: 'wrap', marginBottom: 14 },
  statItem: { width: '50%', marginBottom: 10 },
  statValue: { color: '#A78BFA', fontSize: 15, fontWeight: 'bold', marginBottom: 2 },
  statLabel: { color: '#64748b', fontSize: 11 },
  progressRow: { flexDirection: 'row', alignItems: 'center', gap: 8, marginBottom: 10 },
  progressTrack: { flex: 1, height: 8, backgroundColor: '#2d2d5e', borderRadius: 4, overflow: 'hidden' },
  progressFill: { height: '100%', backgroundColor: '#6C3EF6', borderRadius: 4 },
  progressTxt: { color: '#A78BFA', fontSize: 12, fontWeight: '600', width: 35 },
  bidDate: { color: '#94a3b8', fontSize: 12 },
  sectionTitle: { color: '#fff', fontSize: 16, fontWeight: 'bold', paddingHorizontal: 16, paddingTop: 8, paddingBottom: 10 },
  memberRow: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 8,
    borderRadius: 10,
    padding: 12,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  memberAvatar: {
    width: 38,
    height: 38,
    borderRadius: 19,
    backgroundColor: '#6C3EF6',
    justifyContent: 'center',
    alignItems: 'center',
    marginRight: 10,
  },
  avatarTxt: { color: '#fff', fontWeight: 'bold', fontSize: 15 },
  memberName: { color: '#e2e8f0', fontWeight: '600', fontSize: 14 },
  memberEmail: { color: '#64748b', fontSize: 12 },
  wonBadge: { fontSize: 12, color: '#f59e0b' },
  payRow: {
    flexDirection: 'row',
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 8,
    borderRadius: 10,
    padding: 12,
    borderWidth: 1,
    borderColor: '#2d2d5e',
    alignItems: 'center',
  },
  payName: { color: '#e2e8f0', fontWeight: '600', fontSize: 14, marginBottom: 2 },
  payMeta: { color: '#64748b', fontSize: 12 },
  payStatus: { fontSize: 11, fontWeight: '700', marginBottom: 4 },
  verifyBtn: { backgroundColor: '#10b98122', borderWidth: 1, borderColor: '#10b981', borderRadius: 6, paddingHorizontal: 10, paddingVertical: 4 },
  verifyTxt: { color: '#10b981', fontSize: 11, fontWeight: '600' },
  noData: { color: '#64748b', paddingHorizontal: 16, paddingBottom: 16 },
});
