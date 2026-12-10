import React, { useState, useEffect, useCallback } from 'react';
import { View, Text, ScrollView, StyleSheet, RefreshControl, ActivityIndicator, TouchableOpacity } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';

export default function MyChitsScreen({ navigation }) {
  const { accessToken } = useAuth();
  const [groups, setGroups] = useState([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);

  const fetchMyChits = useCallback(async () => {
    if (!accessToken) return;
    try {
      const res = await fetch(`${API_BASE}/groups`, { headers: apiHeaders(accessToken) });
      if (res.ok) {
        const data = await res.json();
        setGroups(data.groups || []);
      }
    } catch (e) { console.error(e); }
    finally { setLoading(false); setRefreshing(false); }
  }, [accessToken]);

  useEffect(() => { fetchMyChits(); }, [fetchMyChits]);
  const onRefresh = () => { setRefreshing(true); fetchMyChits(); };

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView
        style={styles.scroll}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor="#A78BFA" />}
      >
        <Text style={styles.heading}>My Chits</Text>
        <Text style={styles.subheading}>All chit groups you are part of</Text>

        {loading ? (
          <ActivityIndicator color="#6C3EF6" size="large" style={{ marginTop: 40 }} />
        ) : groups.length === 0 ? (
          <View style={styles.empty}>
            <Text style={styles.emptyIcon}>📋</Text>
            <Text style={styles.emptyTitle}>No Chits Found</Text>
            <Text style={styles.emptyText}>You have not been added to any chit group yet.</Text>
          </View>
        ) : (
          groups.map((group, i) => {
            const paidMonths = group.currentMonth || 0;
            const totalMonths = group.duration || 1;
            const paidAmount = paidMonths * (group.monthlyContribution || 0);
            const totalPool = group.totalAmount || 0;
            const progress = Math.round((paidMonths / totalMonths) * 100);
            const statusColor = group.status === 'active' ? '#10b981' : group.status === 'upcoming' ? '#f59e0b' : '#6b7280';

            return (
              <View key={group.id || i} style={styles.card}>
                <View style={styles.cardTop}>
                  <Text style={styles.groupName}>{group.name}</Text>
                  <View style={[styles.badge, { backgroundColor: statusColor + '22', borderColor: statusColor }]}>
                    <Text style={[styles.badgeTxt, { color: statusColor }]}>{(group.status || 'active').toUpperCase()}</Text>
                  </View>
                </View>

                <View style={styles.infoGrid}>
                  <InfoItem label="Monthly" value={`₹${(group.monthlyContribution || 0).toLocaleString()}`} />
                  <InfoItem label="Duration" value={`${totalMonths} months`} />
                  <InfoItem label="Paid" value={`₹${paidAmount.toLocaleString()}`} />
                  <InfoItem label="Total Pool" value={`₹${totalPool.toLocaleString()}`} />
                  <InfoItem label="Month" value={`${paidMonths}/${totalMonths}`} />
                  <InfoItem label="Members" value={group.totalMembers || 0} />
                </View>

                <View style={styles.progressRow}>
                  <View style={styles.progressTrack}>
                    <View style={[styles.progressFill, { width: `${progress}%` }]} />
                  </View>
                  <Text style={styles.progressLabel}>{progress}%</Text>
                </View>

                {group.nextBidDate && (
                  <Text style={styles.bidDate}>📅 Next Bid: {group.nextBidDate?.split('T')[0] || group.nextBidDate}</Text>
                )}

                <TouchableOpacity
                  style={styles.detailBtn}
                  onPress={() => navigation.navigate('GroupDetails', { groupId: group.id, groupName: group.name })}
                >
                  <Text style={styles.detailBtnTxt}>View Full Details →</Text>
                </TouchableOpacity>
              </View>
            );
          })
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

function InfoItem({ label, value }) {
  return (
    <View style={styles.infoItem}>
      <Text style={styles.infoLabel}>{label}</Text>
      <Text style={styles.infoValue}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  heading: { color: '#fff', fontSize: 20, fontWeight: 'bold', padding: 16, paddingBottom: 4 },
  subheading: { color: '#64748b', fontSize: 13, paddingHorizontal: 16, marginBottom: 12 },
  empty: { alignItems: 'center', paddingVertical: 60, paddingHorizontal: 30 },
  emptyIcon: { fontSize: 50, marginBottom: 12 },
  emptyTitle: { color: '#fff', fontSize: 18, fontWeight: 'bold', marginBottom: 8 },
  emptyText: { color: '#64748b', textAlign: 'center' },
  card: {
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 14,
    borderRadius: 14,
    padding: 16,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  cardTop: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 },
  groupName: { color: '#fff', fontSize: 16, fontWeight: 'bold', flex: 1 },
  badge: { paddingHorizontal: 8, paddingVertical: 3, borderRadius: 6, borderWidth: 1 },
  badgeTxt: { fontSize: 10, fontWeight: '700' },
  infoGrid: { flexDirection: 'row', flexWrap: 'wrap', marginBottom: 12 },
  infoItem: { width: '33%', marginBottom: 10 },
  infoLabel: { color: '#64748b', fontSize: 10, marginBottom: 2 },
  infoValue: { color: '#e2e8f0', fontSize: 13, fontWeight: '600' },
  progressRow: { flexDirection: 'row', alignItems: 'center', gap: 8, marginBottom: 10 },
  progressTrack: { flex: 1, height: 6, backgroundColor: '#2d2d5e', borderRadius: 3, overflow: 'hidden' },
  progressFill: { height: '100%', backgroundColor: '#6C3EF6', borderRadius: 3 },
  progressLabel: { color: '#A78BFA', fontSize: 12, fontWeight: '600', width: 35 },
  bidDate: { color: '#94a3b8', fontSize: 12, marginBottom: 12 },
  detailBtn: {
    borderWidth: 1,
    borderColor: '#4f46e5',
    borderRadius: 8,
    paddingVertical: 10,
    alignItems: 'center',
  },
  detailBtnTxt: { color: '#818cf8', fontWeight: '600' },
});
