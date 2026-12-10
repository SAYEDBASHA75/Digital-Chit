import React from 'react';
import { View, Text, Button, Alert, StyleSheet } from 'react-native';
import { StatusBar } from 'expo-status-bar';

export default function DetailsScreen() {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>Details Page</Text>
      <Text style={styles.body}>
        This is a placeholder where you can add your chit-fund logic.
      </Text>
      <Button
        title="Show Alert"
        onPress={() => Alert.alert('Hello!', 'You are on the Details page!')}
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
  body: {
    fontSize: 16,
    marginVertical: 20,
    textAlign: 'center',
  },
});
