import React, { useState, useEffect, useCallback } from 'react';
import { View, Text, ScrollView, StyleSheet, RefreshControl, ActivityIndicator, TouchableOpacity, Linking } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';

export default function PaymentsScreen({ navigation, route }) {
  const { accessToken, user, profile } = useAuth();
  const [transactions, setTransactions] = useState([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [paying, setPaying] = useState(false);

  // If navigated from Dashboard with a group, show pay modal context
  const group = route?.params?.group;

  const fetchTransactions = useCallback(async () => {
    if (!accessToken) return;
    try {
      const res = await fetch(`${API_BASE}/transactions`, { headers: apiHeaders(accessToken) });
      if (res.ok) {
        const data = await res.json();
        setTransactions(data.transactions || []);
      }
    } catch (e) { console.error(e); }
    finally { setLoading(false); setRefreshing(false); }
  }, [accessToken]);

  useEffect(() => { fetchTransactions(); }, [fetchTransactions]);

  const onRefresh = () => { setRefreshing(true); fetchTransactions(); };

  const handleUPIPay = (upiId, amount, name) => {
    const upiUrl = `upi://pay?pa=${upiId}&pn=${encodeURIComponent(name)}&am=${amount}&cu=INR`;
    Linking.openURL(upiUrl).catch(() => {
      alert('No UPI app found. Please install GPay, PhonePe, or Paytm.');
    });
  };

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView
        style={styles.scroll}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor="#A78BFA" />}
      >
        {/* Pay Now Banner if navigated from a group */}
        {group && (
          <View style={styles.payBanner}>
            <Text style={styles.payBannerTitle}>Pay for: {group.name}</Text>
            <Text style={styles.payBannerAmt}>Amount: ₹{group.monthlyContribution?.toLocaleString()}</Text>
            {group.organizerUpiId ? (
              <TouchableOpacity
                style={styles.upiBtn}
                onPress={() => handleUPIPay(group.organizerUpiId, group.monthlyContribution, group.organizerName || group.name)}
              >
                <Text style={styles.upiBtnTxt}>💳 Pay via UPI</Text>
              </TouchableOpacity>
            ) : (
              <Text style={styles.noUpi}>No UPI ID set for this group.</Text>
            )}
          </View>
        )}

        <Text style={styles.heading}>Payment History</Text>

        {loading ? (
          <ActivityIndicator color="#6C3EF6" size="large" style={{ marginTop: 40 }} />
        ) : transactions.length === 0 ? (
          <EmptyState icon="💳" title="No Transactions Yet" text="Your payment history will appear here after you make payments." />
        ) : (
          transactions.map((tx, i) => (
            <TransactionCard key={tx.id || i} tx={tx} />
          ))
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

function TransactionCard({ tx }) {
  const statusColor = tx.status === 'verified' || tx.status === 'completed' ? '#10b981'
    : tx.status === 'pending' ? '#f59e0b' : '#ef4444';

  return (
    <View style={styles.card}>
      <View style={styles.cardHeader}>
        <View style={{ flex: 1 }}>
          <Text style={styles.cardTitle}>{tx.groupName || tx.group_name || 'Payment'}</Text>
          <Text style={styles.cardSub}>Month {tx.month || '-'} • {tx.createdAt?.split('T')[0] || tx.created_at?.split('T')[0] || '-'}</Text>
        </View>
        <View>
          <Text style={styles.cardAmount}>₹{(tx.amount || 0).toLocaleString()}</Text>
          <View style={[styles.statusBadge, { backgroundColor: statusColor + '22' }]}>
            <Text style={[styles.statusTxt, { color: statusColor }]}>{(tx.status || 'pending').toUpperCase()}</Text>
          </View>
        </View>
      </View>
      {tx.utrNumber && <Text style={styles.utr}>UTR: {tx.utrNumber}</Text>}
      {tx.paymentMethod && <Text style={styles.method}>via {tx.paymentMethod}</Text>}
    </View>
  );
}

function EmptyState({ icon, title, text }) {
  return (
    <View style={styles.empty}>
      <Text style={styles.emptyIcon}>{icon}</Text>
      <Text style={styles.emptyTitle}>{title}</Text>
      <Text style={styles.emptyText}>{text}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  heading: { color: '#fff', fontSize: 18, fontWeight: 'bold', padding: 16, paddingBottom: 8 },
  payBanner: {
    margin: 16,
    backgroundColor: '#16213e',
    borderRadius: 14,
    padding: 18,
    borderWidth: 1,
    borderColor: '#6C3EF6',
  },
  payBannerTitle: { color: '#fff', fontSize: 16, fontWeight: 'bold', marginBottom: 4 },
  payBannerAmt: { color: '#A78BFA', fontSize: 22, fontWeight: 'bold', marginBottom: 14 },
  upiBtn: {
    backgroundColor: '#6C3EF6',
    borderRadius: 10,
    padding: 14,
    alignItems: 'center',
  },
  upiBtnTxt: { color: '#fff', fontWeight: '700', fontSize: 15 },
  noUpi: { color: '#64748b', fontSize: 13 },
  card: {
    backgroundColor: '#1a1a2e',
    marginHorizontal: 16,
    marginBottom: 12,
    borderRadius: 12,
    padding: 14,
    borderWidth: 1,
    borderColor: '#2d2d5e',
  },
  cardHeader: { flexDirection: 'row', alignItems: 'flex-start' },
  cardTitle: { color: '#e2e8f0', fontSize: 15, fontWeight: '600', marginBottom: 2 },
  cardSub: { color: '#64748b', fontSize: 12 },
  cardAmount: { color: '#10b981', fontSize: 16, fontWeight: 'bold', textAlign: 'right', marginBottom: 4 },
  statusBadge: { paddingHorizontal: 7, paddingVertical: 2, borderRadius: 5, alignSelf: 'flex-end' },
  statusTxt: { fontSize: 9, fontWeight: '700' },
  utr: { color: '#94a3b8', fontSize: 11, marginTop: 6 },
  method: { color: '#64748b', fontSize: 11 },
  empty: { alignItems: 'center', paddingVertical: 60, paddingHorizontal: 30 },
  emptyIcon: { fontSize: 50, marginBottom: 12 },
  emptyTitle: { color: '#fff', fontSize: 18, fontWeight: 'bold', marginBottom: 8 },
  emptyText: { color: '#64748b', textAlign: 'center', lineHeight: 20 },
});
