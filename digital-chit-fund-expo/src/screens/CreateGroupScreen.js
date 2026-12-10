import React, { useState } from 'react';
import { View, Text, ScrollView, StyleSheet, TextInput, TouchableOpacity, Alert, ActivityIndicator } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useAuth } from '../contexts/AuthContext';
import { API_BASE, apiHeaders } from '../lib/api';

export default function CreateGroupScreen({ navigation }) {
  const { accessToken, userRole } = useAuth();
  const isAdmin = userRole === 'admin';

  const [form, setForm] = useState({
    name: '',
    totalAmount: '',
    monthlyContribution: '',
    duration: '',
    nextBidDate: '',
    organizerUpiId: '',
  });
  const [loading, setLoading] = useState(false);

  const set = (key, val) => setForm(f => ({ ...f, [key]: val }));

  const handleCreate = async () => {
    if (!form.name || !form.totalAmount || !form.monthlyContribution || !form.duration) {
      Alert.alert('Missing Fields', 'Please fill in all required fields.');
      return;
    }
    if (!isAdmin) {
      Alert.alert('Permission Denied', 'Only admin accounts can create chit groups.');
      return;
    }

    setLoading(true);
    try {
      const payload = {
        name: form.name,
        totalAmount: parseInt(form.totalAmount),
        monthlyContribution: parseInt(form.monthlyContribution),
        duration: parseInt(form.duration),
        nextBidDate: form.nextBidDate || null,
        organizerUpiId: form.organizerUpiId || null,
      };
      const res = await fetch(`${API_BASE}/groups`, {
        method: 'POST',
        headers: apiHeaders(accessToken),
        body: JSON.stringify(payload),
      });
      const data = await res.json();
      if (res.ok) {
        Alert.alert('✅ Success', `Group "${form.name}" created!`, [
          { text: 'OK', onPress: () => navigation.navigate('Dashboard') },
        ]);
      } else {
        Alert.alert('Error', data.error || 'Failed to create group.');
      }
    } catch (e) {
      Alert.alert('Error', 'Network error. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  if (!isAdmin) {
    return (
      <SafeAreaView style={styles.safe} edges={['bottom']}>
        <View style={styles.denied}>
          <Text style={styles.deniedIcon}>🔒</Text>
          <Text style={styles.deniedTitle}>Admin Only</Text>
          <Text style={styles.deniedText}>Only admin accounts can create chit groups. Contact your admin to upgrade your role.</Text>
        </View>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView style={styles.safe} edges={['bottom']}>
      <ScrollView style={styles.scroll} keyboardShouldPersistTaps="handled">
        <Text style={styles.heading}>Create Chit Group</Text>
        <Text style={styles.subheading}>Fill in the details to create a new chit fund group</Text>

        <View style={styles.form}>
          <Field label="Group Name *" placeholder="e.g. APEX Group" value={form.name} onChangeText={v => set('name', v)} />
          <Field label="Total Amount (₹) *" placeholder="e.g. 10000" value={form.totalAmount} onChangeText={v => set('totalAmount', v)} keyboardType="numeric" />
          <Field label="Monthly Contribution (₹) *" placeholder="e.g. 1000" value={form.monthlyContribution} onChangeText={v => set('monthlyContribution', v)} keyboardType="numeric" />
          <Field label="Duration (Months) *" placeholder="e.g. 10" value={form.duration} onChangeText={v => set('duration', v)} keyboardType="numeric" />
          <Field label="Next Bid Date" placeholder="YYYY-MM-DD" value={form.nextBidDate} onChangeText={v => set('nextBidDate', v)} />
          <Field label="Your UPI ID (optional)" placeholder="yourname@upi" value={form.organizerUpiId} onChangeText={v => set('organizerUpiId', v)} keyboardType="email-address" />

          <TouchableOpacity style={styles.createBtn} onPress={handleCreate} disabled={loading}>
            {loading ? (
              <ActivityIndicator color="#fff" />
            ) : (
              <Text style={styles.createBtnTxt}>✅ Create Group</Text>
            )}
          </TouchableOpacity>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

function Field({ label, placeholder, value, onChangeText, keyboardType }) {
  return (
    <View style={styles.fieldWrap}>
      <Text style={styles.label}>{label}</Text>
      <TextInput
        style={styles.input}
        placeholder={placeholder}
        placeholderTextColor="#64748b"
        value={value}
        onChangeText={onChangeText}
        keyboardType={keyboardType || 'default'}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: '#0f0f1a' },
  scroll: { flex: 1 },
  heading: { color: '#fff', fontSize: 20, fontWeight: 'bold', padding: 16, paddingBottom: 4 },
  subheading: { color: '#64748b', fontSize: 13, paddingHorizontal: 16, marginBottom: 16 },
  form: { paddingHorizontal: 16 },
  fieldWrap: { marginBottom: 16 },
  label: { color: '#a0aec0', fontSize: 13, marginBottom: 6, fontWeight: '500' },
  input: {
    backgroundColor: '#1a1a2e',
    borderWidth: 1,
    borderColor: '#2d2d5e',
    borderRadius: 10,
    paddingHorizontal: 14,
    paddingVertical: 12,
    color: '#e2e8f0',
    fontSize: 15,
  },
  createBtn: {
    backgroundColor: '#6C3EF6',
    borderRadius: 12,
    paddingVertical: 16,
    alignItems: 'center',
    marginTop: 8,
    marginBottom: 30,
  },
  createBtnTxt: { color: '#fff', fontWeight: '700', fontSize: 16 },
  denied: { flex: 1, justifyContent: 'center', alignItems: 'center', padding: 30 },
  deniedIcon: { fontSize: 60, marginBottom: 16 },
  deniedTitle: { color: '#fff', fontSize: 22, fontWeight: 'bold', marginBottom: 10 },
  deniedText: { color: '#64748b', textAlign: 'center', lineHeight: 22 },
});
