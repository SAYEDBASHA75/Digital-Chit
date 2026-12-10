import React from 'react';
import { View, Text, Button, StyleSheet } from 'react-native';
import { supabase } from '../lib/supabase';
import { StatusBar } from 'expo-status-bar';

export default function HomeScreen({ navigation }) {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>Digital Chit Fund</Text>
      <Text style={styles.subtitle}>
        Welcome! You are successfully logged in.
      </Text>
      
      <Button
        title="Go to Details"
        onPress={() => navigation.navigate('Details')}
      />
      
      <View style={styles.spacer} />
      
      <Button
        title="Sign Out"
        color="red"
        onPress={() => supabase.auth.signOut()}
      />
      <StatusBar style="auto" />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    padding: 20,
    justifyContent: 'center',
    alignItems: 'center',
    backgroundColor: '#fff',
  },
  title: {
    fontSize: 28,
    fontWeight: 'bold',
    marginBottom: 10,
  },
  subtitle: {
    fontSize: 16,
    color: '#666',
    marginBottom: 30,
    textAlign: 'center',
  },
  spacer: {
    height: 20,
  },
});
