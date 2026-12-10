import React from 'react';
import { NavigationContainer } from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { createDrawerNavigator } from '@react-navigation/drawer';
import { ActivityIndicator, View, StyleSheet } from 'react-native';
import { SafeAreaProvider } from 'react-native-safe-area-context';

import { AuthProvider, useAuth } from './src/contexts/AuthContext';
import { LanguageProvider } from './src/contexts/LanguageContext';
import AuthScreen from './src/screens/AuthScreen';
import DashboardScreen from './src/screens/DashboardScreen';
import MyChitsScreen from './src/screens/MyChitsScreen';
import PaymentsScreen from './src/screens/PaymentsScreen';
import MembersScreen from './src/screens/MembersScreen';
import KycScreen from './src/screens/KycScreen';
import ProfileScreen from './src/screens/ProfileScreen';
import CreateGroupScreen from './src/screens/CreateGroupScreen';
import GroupDetailsScreen from './src/screens/GroupDetailsScreen';
import CustomDrawer from './src/components/CustomDrawer';

const Stack = createNativeStackNavigator();
const Drawer = createDrawerNavigator();

function DrawerNavigator() {
  return (
    <Drawer.Navigator
      drawerContent={(props) => <CustomDrawer {...props} />}
      screenOptions={{
        headerStyle: { backgroundColor: '#6C3EF6' },
        headerTintColor: '#fff',
        headerTitleStyle: { fontWeight: 'bold' },
        drawerStyle: { backgroundColor: '#1a1a2e', width: 260 },
        drawerActiveTintColor: '#A78BFA',
        drawerInactiveTintColor: '#94a3b8',
        drawerLabelStyle: { fontSize: 15 },
      }}
    >
      <Drawer.Screen name="Dashboard" component={DashboardScreen} options={{ title: 'Dashboard' }} />
      <Drawer.Screen name="MyChits" component={MyChitsScreen} options={{ title: 'My Chits' }} />
      <Drawer.Screen name="Payments" component={PaymentsScreen} options={{ title: 'Payments' }} />
      <Drawer.Screen name="Members" component={MembersScreen} options={{ title: 'Members' }} />
      <Drawer.Screen name="KYCUpload" component={KycScreen} options={{ title: 'KYC Upload' }} />
      <Drawer.Screen name="Profile" component={ProfileScreen} options={{ title: 'Profile' }} />
      <Drawer.Screen name="CreateGroup" component={CreateGroupScreen} options={{ title: 'Create Group' }} />
    </Drawer.Navigator>
  );
}

function AppNavigator() {
  const { user, isLoading } = useAuth();

  if (isLoading) {
    return (
      <View style={styles.loading}>
        <ActivityIndicator size="large" color="#6C3EF6" />
      </View>
    );
  }

  return (
    <NavigationContainer>
      <Stack.Navigator screenOptions={{ headerShown: false }}>
        {user ? (
          <>
            <Stack.Screen name="Main" component={DrawerNavigator} />
            <Stack.Screen
              name="GroupDetails"
              component={GroupDetailsScreen}
              options={{ headerShown: true, title: 'Group Details', headerStyle: { backgroundColor: '#6C3EF6' }, headerTintColor: '#fff' }}
            />
          </>
        ) : (
          <Stack.Screen name="Auth" component={AuthScreen} />
        )}
      </Stack.Navigator>
    </NavigationContainer>
  );
}

export default function App() {
  return (
    <SafeAreaProvider>
      <LanguageProvider>
      <AuthProvider>
        <AppNavigator />
      </AuthProvider>
      </LanguageProvider>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  loading: { flex: 1, justifyContent: 'center', alignItems: 'center', backgroundColor: '#0f0f1a' },
});
