import React, { useState, useEffect, useCallback } from 'react';
import {
  View, Text, ScrollView, TouchableOpacity, StyleSheet,
  RefreshControl, ActivityIndicator, Alert
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';

export default function DashboardScreen({ navigation }) {
  const { accessToken, userRole, user, profile } = useAuth();
  const [groups, setGroups] = useState([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);

  const fetchGroups = useCallback(async () => {
    if (!accessToken) return;
    try {
      const res = await fetch(`${API_BASE}/groups`, { headers: apiHeaders(accessToken) });
      if (res.ok) {
        const data = await res.json();
        setGroups(data.groups || []);
      }
    } catch (e) {
      console.error('fetchGroups error:', e);
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, [accessToken]);

  useEffect(() => { fetchGroups(); }, [fetchGroups]);

  const onRefresh = () => { setRefreshing(true); fetchGroups(); };

  const totalInvested = groups.reduce((sum, g) => sum + (g.monthlyContribution * g.currentMonth), 0);
  const totalMembers = groups.reduce((sum, g) => sum + (g.totalMembers || 0), 0);
  const name = profile?.name || user?.user_metadata?.name || user?.email?.split('@')[0] || 'User';
  const isAdmin = userRole === 'admin';

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView
        style={styles.scroll}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor="#A78BFA" />}
      >
        {/* Welcome Banner */}
        <View style={styles.banner}>
          <Text style={styles.greeting}>Welcome back,</Text>
          <Text style={styles.userName}>{name} {isAdmin && '👑'}</Text>
          {isAdmin && <View style={styles.roleChip}><Text style={styles.roleChipTxt}>Admin</Text></View>}
        </View>

        {/* Stats Row */}
        <View style={styles.statsRow}>
          <StatCard icon="📊" label="Active Groups" value={groups.length} color="#6C3EF6" />
          <StatCard icon="₹" label="Total Invested" value={`₹${totalInvested.toLocaleString()}`} color="#0ea5e9" />
          <StatCard icon="👥" label="Members" value={totalMembers} color="#10b981" />
        </View>

        {/* Header */}
        <View style={styles.sectionHeader}>
          <Text style={styles.sectionTitle}>Your Chit Groups</Text>
          {isAdmin && (
            <TouchableOpacity
              style={styles.createBtn}
              onPress={() => navigation.navigate('CreateGroup')}
            >
              <Text style={styles.createBtnTxt}>+ Create</Text>
            </TouchableOpacity>
          )}
        </View>

        {loading ? (
          <ActivityIndicator color="#6C3EF6" size="large" style={{ marginTop: 40 }} />
        ) : groups.length === 0 ? (
          <View style={styles.emptyState}>
            <Text style={styles.emptyIcon}>🏦</Text>
            <Text style={styles.emptyTitle}>No Chit Groups Yet</Text>
            <Text style={styles.emptyText}>
              {isAdmin ? 'Tap "+ Create" to start your first chit group.' : 'You haven\'t been added to any group yet.'}
            </Text>
          </View>
        ) : (
          groups.map((group) => (
            <GroupCard
              key={group.id}
              group={group}
              onViewDetails={() => navigation.navigate('GroupDetails', { groupId: group.id, groupName: group.name })}
              onPayNow={() => navigation.navigate('Payments', { group })}
            />
          ))
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

function StatCard({ icon, label, value, color }) {
  return (
    <View style={[styles.statCard, { borderTopColor: color }]}>
      <Text style={styles.statIcon}>{icon}</Text>
      <Text style={[styles.statValue, { color }]}>{value}</Text>
      <Text style={styles.statLabel}>{label}</Text>
    </View>
  );
}

function GroupCard({ group, onViewDetails, onPayNow }) {
  const progress = group.duration > 0 ? Math.round((group.currentMonth / group.duration) * 100) : 0;
  const statusColor = group.status === 'active' ? '#10b981' : group.status === 'upcoming' ? '#f59e0b' : '#6b7280';

  return (
    <View style={styles.groupCard}>
      <View style={styles.groupCardHeader}>
        <View style={{ flex: 1 }}>
          <Text style={styles.groupName}>{group.name}</Text>
          <Text style={styles.groupSub}>{group.currentMonth} of {group.duration} Months</Text>
        </View>
        <View style={[styles.statusBadge, { backgroundColor: statusColor + '22', borderColor: statusColor }]}>
          <Text style={[styles.statusTxt, { color: statusColor }]}>{group.status?.toUpperCase()}</Text>
        </View>
      </View>

      <View style={styles.groupMeta}>
        <MetaItem icon="₹" label="Monthly" value={`₹${(group.monthlyContribution || 0).toLocaleString()}`} />
        <MetaItem icon="👥" label="Members" value={group.totalMembers || 0} />
        <MetaItem icon="💰" label="Total Pool" value={`₹${(group.totalAmount || 0).toLocaleString()}`} />
      </View>

      {/* Progress Bar */}
      <View style={styles.progressSection}>
        <View style={styles.progressTrack}>
          <View style={[styles.progressFill, { width: `${progress}%` }]} />
        </View>
        <Text style={styles.progressTxt}>{progress}%</Text>
      </View>

      {group.nextBidDate && (
        <Text style={styles.nextBid}>📅 Next Bid: {group.nextBidDate?.split('T')[0] || group.nextBidDate}</Text>
      )}

      <View style={styles.groupActions}>
        <TouchableOpacity style={styles.detailsBtn} onPress={onViewDetails}>
          <Text style={styles.detailsBtnTxt}>View Details</Text>
        </TouchableOpacity>
        <TouchableOpacity style={styles.payBtn} onPress={onPayNow}>
          <Text style={styles.payBtnTxt}>💳 Pay Now</Text>
        </TouchableOpacity>
      </View>
    </View>
  );
}

function MetaItem({ icon, label, value }) {
  return (
    <View style={styles.metaItem}>
      <Text style={styles.metaLabel}>{icon} {label}</Text>
      <Text style={styles.metaValue}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  banner: {
    backgroundColor: '#16213e',
    padding: 20,
    borderBottomWidth: 1,
    borderBottomColor: '#2d2d5e',
  },
  greeting: { color: '#94a3b8', fontSize: 13 },
  userName: { color: '#fff', fontSize: 22, fontWeight: 'bold', marginBottom: 6 },
  roleChip: {
    alignSelf: 'flex-start',
    backgroundColor: '#6C3EF633',
    paddingHorizontal: 10,
    paddingVertical: 3,
    borderRadius: 10,
    borderWidth: 1,
    borderColor: '#6C3EF6',
  },
  roleChipTxt: { color: '#A78BFA', fontSize: 12, fontWeight: '600' },
  statsRow: { flexDirection: 'row', padding: 16, gap: 10 },
  statCard: {
    flex: 1,
    backgroundColor: '#1a1a2e',
    borderRadius: 12,
    padding: 12,
    alignItems: 'center',
    borderTopWidth: 3,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  statIcon: { fontSize: 20, marginBottom: 4 },
  statValue: { fontSize: 16, fontWeight: 'bold', marginBottom: 2 },
  statLabel: { color: '#64748b', fontSize: 10, textAlign: 'center' },
  sectionHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingHorizontal: 16,
    paddingVertical: 8,
  },
  sectionTitle: { color: '#fff', fontSize: 17, fontWeight: 'bold' },
  createBtn: {
    backgroundColor: '#6C3EF6',
    paddingHorizontal: 14,
    paddingVertical: 7,
    borderRadius: 8,
  },
  createBtnTxt: { color: '#fff', fontWeight: '600', fontSize: 13 },
  emptyState: { alignItems: 'center', paddingVertical: 60, paddingHorizontal: 30 },
  emptyIcon: { fontSize: 50, marginBottom: 12 },
  emptyTitle: { color: '#fff', fontSize: 18, fontWeight: 'bold', marginBottom: 8 },
  emptyText: { color: '#64748b', textAlign: 'center', lineHeight: 20 },
  groupCard: {
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 14,
    borderRadius: 14,
    padding: 16,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  groupCardHeader: { flexDirection: 'row', alignItems: 'flex-start', marginBottom: 12 },
  groupName: { color: '#fff', fontSize: 16, fontWeight: 'bold', marginBottom: 2 },
  groupSub: { color: '#64748b', fontSize: 12 },
  statusBadge: {
    paddingHorizontal: 8,
    paddingVertical: 3,
    borderRadius: 6,
    borderWidth: 1,
    marginLeft: 8,
  },
  statusTxt: { fontSize: 10, fontWeight: '700' },
  groupMeta: { flexDirection: 'row', justifyContent: 'space-between', marginBottom: 12 },
  metaItem: { flex: 1, alignItems: 'center' },
  metaLabel: { color: '#64748b', fontSize: 10, marginBottom: 2 },
  metaValue: { color: '#e2e8f0', fontSize: 13, fontWeight: '600' },
  progressSection: { flexDirection: 'row', alignItems: 'center', marginBottom: 10, gap: 8 },
  progressTrack: { flex: 1, height: 6, backgroundColor: '#2d2d5e', borderRadius: 3, overflow: 'hidden' },
  progressFill: { height: '100%', backgroundColor: '#6C3EF6', borderRadius: 3 },
  progressTxt: { color: '#A78BFA', fontSize: 12, fontWeight: '600', width: 35, textAlign: 'right' },
  nextBid: { color: '#94a3b8', fontSize: 12, marginBottom: 12 },
  groupActions: { flexDirection: 'row', gap: 10 },
  detailsBtn: {
    flex: 1,
    borderWidth: 1,
    borderColor: '#4f46e5',
    borderRadius: 8,
    paddingVertical: 10,
    alignItems: 'center',
  },
  detailsBtnTxt: { color: '#818cf8', fontWeight: '600', fontSize: 13 },
  payBtn: {
    flex: 1,
    backgroundColor: '#10b981',
    borderRadius: 8,
    paddingVertical: 10,
    alignItems: 'center',
  },
  payBtnTxt: { color: '#fff', fontWeight: '600', fontSize: 13 },
});
