# Digital Chit Fund Application — Technical Architecture & Details

This document provides a comprehensive overview of the technical stack, tools, databases, and platform architectures used in the Digital Chit Fund application.

---

## 1. Project Overview
The **Digital Chit Fund Application** is a modern, web-native and mobile-native financial platform. It enables the creation, management, bidding, dividend distribution, payment processing, and auditing of digital chit fund groups. The app features real-time bidding, user KYC verification, automated EMI/installment scheduling, late-fee management, ledger logging, and an integrated AI chatbot assistant.

---

## 2. Frontend Architecture & Technology Stack

The client application is built as a single-page application (SPA) designed to compile to both modern browsers and native mobile web views.

*   **Primary Language**: **TypeScript (TSX)** and **JavaScript (ES6+)**.
*   **Core Library**: **React (v18.3.1)** for component-driven UI rendering and state management.
*   **Build Tool & Bundler**: **Vite (v6)** for fast development server hot-module replacement and optimized tree-shaken production bundles.
*   **Styling & Design System**:
    *   **Tailwind CSS (v4)**: Utilized for utility-first responsive styling and layout.
    *   **Material UI (MUI v7)**: Used for select iconography and specialized UI components.
    *   **Radix UI**: Headless accessibility primitives (Accordion, Dialog, Tabs, Switch, Dropdown Menu, etc.) styled with Tailwind CSS for accessible custom widgets.
    *   **Motion**: Modern animations library for UI transitions and hover micro-animations.
*   **Key Modules**:
    *   `LoginPage.tsx`: Handles credential sign-in and user registration options.
    *   `ChitGroupDetails.tsx`: Contains auction bidding dashboards, member lists, and billing ledgers.
    *   `AIChatbot.tsx`: Integrates an interactive conversational AI interface for support.
    *   `PaymentDialog.tsx` & `AdminPaymentCollection.tsx`: Handles user transaction deposits and admin payment updates.

---

## 3. Backend Architecture & Technology Stack

The backend is serverless, relying on micro-services and serverless database edge environments.

*   **Runtime Environment**: **Deno** hosted on **Supabase Edge Functions**.
    *   Deno natively executes **TypeScript** and JavaScript code, resolving external dependencies via JavaScript Registry (JSR) or URL imports, omitting the need for a local `node_modules` backend setup.
*   **Web Framework**: **Hono** (a fast, lightweight router).
    *   Enables standard routing middleware, CORS policy configurations, logging, and JSON payload handling.
*   **Key Functionality**:
    *   `/auth/signup` and `/auth/signin`: Managed via Hono endpoints that interact with Supabase authentication.
    *   `kv_store.tsx`: A custom database-driven key-value module mapping structured keys (e.g. `auth:email:*`, `user:*:role`) to values using PostgreSQL JSONB queries.

---

## 4. Database & Storage Architecture

Data persistence is managed using **Supabase** (powered by AWS infrastructure).

*   **Relational Database**: **PostgreSQL**
    *   Used for structured relational tables (chit groups, enrollments, bids, installments, transactions).
*   **JSON Key-Value Store**: Powered by a unified table named `kv_store_ca64c5bf` containing:
    *   `key`: `TEXT NOT NULL PRIMARY KEY`
    *   `value`: `JSONB NOT NULL`
    *   Allows schema-less document storage in PostgreSQL with rapid retrieval indexes.
*   **Storage Buckets**: **Supabase Storage**
    *   A secure bucket (`make-ca64c5bf-docs`) is initialized to store private documents such as user identity documents, KYC papers, and receipt images.

---

## 5. Android Mobile Conversion

The web application is converted into a native Android app using a hybrid shell.

*   **Framework**: **Ionic Capacitor (v8)**
*   **Execution Model**:
    *   The compiled web build directory (`dist/`) containing index.html, JS chunks, and CSS files is copied directly into a native Android template (`/android`).
    *   At runtime, Capacitor instantiates a native **Android WebView** (Chromium rendering engine) to host and render the web assets locally on the device.
*   **Native Bridge**:
    *   Capacitor sets up a JavaScript-to-Native bridge. When JS calls native capabilities (e.g. camera, local notifications, biometrics), the call is bridged to native Android code.
*   **Android Code Language**:
    *   The shell and generated plugins in the `/android` directory are written in **Kotlin** and **Java**.
*   **Native Compilation Tool**:
    *   **Gradle Wrapper** (invoked via `gradlew` or Android Studio) compiles the Kotlin/Java classes, resources, assets, and AndroidManifest configuration into a debug or release native Android package (**APK** or **AAB**).

---

## 6. Testing & Quality Assurance

The workspace features a high-fidelity testing harness.

*   **Framework**: **Mocha** and **Chai**.
*   **E2E Test Suite (`/e2e`)**:
    *   Generates a test matrix of 300 unique tests by cross-referencing features (registration, bidding, default alerts) against 10 scenarios (boundary values, duplicates, expired sessions) and 5 client contexts.
    *   Generates an Excel Report (`E2E_Test_Report_*.xlsx`) using **ExcelJS**.
*   **Unit Test Suite (`/tests/unit`)**:
    *   Comprises 300 unique unit tests grouped across 15 specs (one per API module) to test individual server validation constraints, mutex locks, and token checks.
    *   Runs programmatical uniqueness checks asserting that no duplicate test titles exist before files compile.
