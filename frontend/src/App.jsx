import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { useSelector } from 'react-redux';
import React, { Suspense, lazy, useCallback, useEffect, useRef, useState } from 'react';
import { API_URL } from './utils/constants';
import './App.css';

const Login = lazy(() => import('./pages/auth/Login'));
const Register = lazy(() => import('./pages/auth/Register'));
const Home = lazy(() => import('./pages/Home'));
const NotFound = lazy(() => import('./pages/NotFound'));
const Dashboard = lazy(() => import('./pages/Dashboard'));
const AccountsPage = lazy(() => import('./pages/AccountsPage'));
const AllTransactions = lazy(() => import('./pages/AllTransactions'));
const TransactionDetail = lazy(() => import('./pages/TransactionDetail'));
const AccountSettings = lazy(() => import('./pages/AccountSettings'));
const Settings = lazy(() => import('./pages/Settings'));
const Expenses = lazy(() => import('./pages/Expenses'));
const Income = lazy(() => import('./pages/Income'));
const Transfers = lazy(() => import('./pages/Transfers'));
const Categories = lazy(() => import('./pages/Categories'));
const PaymentTypes = lazy(() => import('./pages/PaymentTypes'));
const CategoryAnalytics = lazy(() => import('./pages/CategoryAnalytics'));
const Budgets = lazy(() => import('./pages/Budgets'));
const Savings = lazy(() => import('./pages/Savings'));
const Repayments = lazy(() => import('./pages/Repayments'));

const HEALTH_CHECK_INTERVAL_MS = 2000;
const HEALTH_REQUEST_TIMEOUT_MS = 5000;
const STARTUP_TIMEOUT_MS = 70000;

const ProtectedRoute = ({ children }) => {
  const { isAuthenticated } = useSelector((state) => state.auth);
  return isAuthenticated ? children : <Navigate to='/login' replace />;
};

const PublicRoute = ({ children }) => {
  const { isAuthenticated } = useSelector((state) => state.auth);
  return !isAuthenticated ? children : <Navigate to='/' replace />;
};

function App() {
  const theme = useSelector((state) => state.ui.theme);
  const [connectionStatus, setConnectionStatus] = useState('connecting');
  const connectionAttempt = useRef(null);

  const checkBackendConnection = useCallback(async () => {
    connectionAttempt.current?.abort();

    const controller = new AbortController();
    connectionAttempt.current = controller;
    setConnectionStatus('connecting');

    const startupTimeoutId = window.setTimeout(() => {
      controller.abort();
      if (connectionAttempt.current === controller) {
        setConnectionStatus('failed');
      }
    }, STARTUP_TIMEOUT_MS);

    try {
      while (connectionAttempt.current === controller && !controller.signal.aborted) {
        const healthController = new AbortController();
        const healthTimeoutId = window.setTimeout(
          () => healthController.abort(),
          HEALTH_REQUEST_TIMEOUT_MS,
        );

        try {
          const response = await fetch(`${API_URL}/health`, {
            signal: healthController.signal,
          });
          if (response.ok) {
            const health = await response.json();
            if (
              health.success === true &&
              connectionAttempt.current === controller &&
              !controller.signal.aborted
            ) {
              setConnectionStatus('connected');
              return;
            }
          }
        } catch {
          // The backend may still be waking up. Keep polling until the 70s limit.
        } finally {
          window.clearTimeout(healthTimeoutId);
        }

        if (connectionAttempt.current !== controller || controller.signal.aborted) break;

        await new Promise((resolve) => window.setTimeout(resolve, HEALTH_CHECK_INTERVAL_MS));
      }
    } finally {
      window.clearTimeout(startupTimeoutId);
    }
  }, []);

  useEffect(() => {
    document.documentElement.classList.toggle('dark', theme === 'dark');
    document.documentElement.style.colorScheme = theme;
  }, [theme]);

  useEffect(() => {
    checkBackendConnection();
    return () => connectionAttempt.current?.abort();
  }, [checkBackendConnection]);

  if (connectionStatus !== 'connected') {
    const isConnecting = connectionStatus === 'connecting';

    return (
      <main className='connection-screen min-h-screen bg-gradient-to-br from-primary-50 via-white to-background flex items-center justify-center p-4'>
        <div className='w-full max-w-md'>
          <div className='text-center mb-8'>
            <h1 className='text-4xl font-bold text-primary-600 mb-2'>Expense Manager</h1>
            <p className='text-gray-600'>Manage your finances with ease</p>
          </div>

          <section className='card fade-in text-center' aria-live='polite'>
            {isConnecting ? (
              <>
                <div className='spinner connection-spinner' aria-hidden='true' />
                <h2 className='text-2xl font-bold text-gray-900 mb-3'>Connecting to server</h2>
                <p className='text-gray-600'>Please wait while we connect to the backend.</p>
              </>
            ) : (
              <>
                <h2 className='text-2xl font-bold text-gray-900 mb-3'>Connection failed</h2>
                <p className='text-gray-600 mb-6'>
                  We couldn&apos;t connect to the server. Check your connection and try again.
                </p>
                <button type='button' className='btn btn-primary' onClick={checkBackendConnection}>
                  Retry
                </button>
              </>
            )}
          </section>
        </div>
      </main>
    );
  }

  return (
    <BrowserRouter>
      <div className='app-container'>
        <Suspense fallback={<div className='text-center py-8'>Loading...</div>}>
          <Routes>
            <Route
              path='/login'
              element={
                <PublicRoute>
                  <Login />
                </PublicRoute>
              }
            />
            <Route
              path='/register'
              element={
                <PublicRoute>
                  <Register />
                </PublicRoute>
              }
            />

            <Route
              path='/'
              element={
                <ProtectedRoute>
                  <Home />
                </ProtectedRoute>
              }
            />
            <Route
              path='/accounts'
              element={
                <ProtectedRoute>
                  <AccountsPage />
                </ProtectedRoute>
              }
            />
            <Route
              path='/expenses'
              element={
                <ProtectedRoute>
                  <Expenses />
                </ProtectedRoute>
              }
            />
            <Route
              path='/income'
              element={
                <ProtectedRoute>
                  <Income />
                </ProtectedRoute>
              }
            />
            <Route
              path='/transfers'
              element={
                <ProtectedRoute>
                  <Transfers />
                </ProtectedRoute>
              }
            />
            <Route
              path='/categories'
              element={
                <ProtectedRoute>
                  <Categories />
                </ProtectedRoute>
              }
            />
            <Route
              path='/payment-types'
              element={
                <ProtectedRoute>
                  <PaymentTypes />
                </ProtectedRoute>
              }
            />
            <Route
              path='/accounts/:accountId/categories'
              element={
                <ProtectedRoute>
                  <Categories />
                </ProtectedRoute>
              }
            />
            <Route
              path='/accounts/:accountId/payment-types'
              element={
                <ProtectedRoute>
                  <PaymentTypes />
                </ProtectedRoute>
              }
            />
            <Route
              path='/category-analytics'
              element={
                <ProtectedRoute>
                  <CategoryAnalytics />
                </ProtectedRoute>
              }
            />
            <Route
              path='/accounts/:accountId/budgets'
              element={
                <ProtectedRoute>
                  <Budgets />
                </ProtectedRoute>
              }
            />
            <Route
              path='/savings'
              element={
                <ProtectedRoute>
                  <Savings />
                </ProtectedRoute>
              }
            />
            <Route
              path='/repayments'
              element={
                <ProtectedRoute>
                  <Repayments />
                </ProtectedRoute>
              }
            />
            <Route
              path='/settings'
              element={
                <ProtectedRoute>
                  <Settings />
                </ProtectedRoute>
              }
            />
            <Route
              path='/accounts/:accountId'
              element={
                <ProtectedRoute>
                  <Dashboard />
                </ProtectedRoute>
              }
            />

            <Route
              path='/accounts/:accountId/transactions'
              element={
                <ProtectedRoute>
                  <AllTransactions />
                </ProtectedRoute>
              }
            />
            <Route
              path='/accounts/:accountId/transaction/:id'
              element={
                <ProtectedRoute>
                  <TransactionDetail />
                </ProtectedRoute>
              }
            />
            <Route
              path='/accounts/:accountId/settings'
              element={
                <ProtectedRoute>
                  <AccountSettings />
                </ProtectedRoute>
              }
            />

            <Route path='*' element={<NotFound />} />
          </Routes>
        </Suspense>
      </div>
    </BrowserRouter>
  );
}

export default App;
