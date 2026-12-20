# ParcelProof — Courier Dispute Evidence Management System

ParcelProof is a professional MERN stack web application engineered for online sellers and e-commerce enterprises operating in Pakistan. It maintains structured shipment records and preserves cryptographically verified packaging evidence (photos, video footage, shipping labels, and booking receipts) for arbitrating courier shortage claims, damaged delivery disputes, and customer return discrepancies with major carriers such as **TCS**, **Leopards**, **M&P**, and **Pakistan Post**.

---

## Application Previews

| Overview Dashboard | Parcel & Shipment Management |
| :---: | :---: |
| ![Overview Dashboard](screenshots/01-dashboard.png) | ![Parcel Management](screenshots/02-parcels.png) |

| Packing Evidence Library |
| :---: |
| ![Evidence Library](screenshots/03-evidence.png) |

---

## 1. Core Architecture & Modules

The system encompasses six core business modules along with an integrated Overview Dashboard:

### Functional End-to-End Modules

1. **Authentication & Seller Profile** (Web and Flutter)
   - Seller registration with shop identity and phone validation.
   - Secure login powered by **bcryptjs** (salt rounds = 10) and **JWT** (JSON Web Tokens).
   - Protected routes with bearer token authentication headers and HttpOnly cookie fallback.
   - Seller profile management (shop name, official phone, warehouse address; email read-only).
   - Authenticated password modification verifying current credentials.

2. **Parcel & Shipment Management** (Web and Flutter)
   - Complete CRUD lifecycle for consignments.
   - Standardized parcel code generation (`PRCL-XXXXXX`) and e-commerce order association.
   - Tracking reference recording for Pakistani couriers (**TCS**, **Leopards**, **M&P**, **Pakistan Post**, **Other**).
   - Manual courier status management (`Booked`, `In Transit`, `Out for Delivery`, `Delivered`, `Returned`, `Cancelled`).
   - Immutable shipment custody timeline recording state changes, timestamps, and milestone notes.
   - Strict seller-scoped ownership enforcement across all queries.

3. **Packing Evidence Management** (Web and Flutter)
   - Multi-format digital evidence intake: **JPG**, **JPEG**, **PNG**, **WEBP**, **MP4**, and **PDF**.
   - Storage limits enforced: Images & PDFs up to **10 MB**, Videos up to **50 MB**.
   - Streamed **SHA-256 cryptographic digest computation** upon file receipt via Node.js `crypto`.
   - Stored in a private, non-public backend directory (`server/storage/uploads`).
   - Authenticated streaming endpoint for inline media preview and file download.
   - Real-time **Integrity Verification**: recalculates the SHA-256 checksum from physical disk bytes and validates against the recorded baseline using timing-safe comparison.

4. **Return Inspection & Comparison** (Web and Flutter)
   - Seller-scoped return audit records linked to original parcels.
   - Editable inspection checklist, notes, outcome, and attached parcel evidence.

5. **Dispute Case Management** (Web and Flutter)
   - Seller-scoped claim dossiers with claim amounts, linked evidence, and status timeline.
   - Print-ready case dossiers; no external courier filing integration is implied.

6. **Reports & Analytics** (Web and Flutter)
   - Date- and courier-filtered delivery, evidence coverage, return, and dispute metrics.
   - CSV parcel export and browser/mobile print-to-PDF output generated from stored records.

### Shared Screen

- **Overview Dashboard**
  - Aggregated real-time metrics computed directly via MongoDB aggregation pipelines (`$match`, `$group`).
  - Active parcel counts, delivery completion ratios, and total declared inventory value.
  - Quick action shortcuts to register parcels, upload evidence, and review inventory.

---

## 2. Technology Stack

### Frontend
- **Framework**: React.js 18 with Vite
- **Routing**: React Router DOM (v6)
- **State Management**: React Context API (`AuthContext`)
- **API Client**: Axios with request/response interceptors
- **Styling**: Tailwind CSS (White, Charcoal Black, Red design system)
- **Icons**: Lucide React
- **Typography**: Manrope (headings) & Inter (body text)

### Mobile
- **Framework**: Flutter / Dart
- **API**: Shared authenticated Express REST endpoints
- **Capabilities**: Seller authentication, parcels, evidence upload, image/video/PDF preview, integrity checks, downloads, returns, disputes, reports, and account settings.

### Backend
- **Runtime**: Node.js & Express.js
- **Architecture**: MVC RESTful API architecture
- **Security**: Helmet, CORS, and Express Rate Limit (brute force protection on auth endpoints)
- **Authentication**: JWT (`jsonwebtoken`) & `bcryptjs`
- **File Uploads**: Multer with disk storage and MIME validation
- **Cryptography**: Node.js built-in `crypto` for SHA-256 calculation and timing-safe verification
- **Database ODM**: Mongoose

### Database
- **Engine**: MongoDB Community Server / MongoDB Atlas
- **Data Models**: `User`, `Parcel`, `Evidence`, `ReturnAudit`, and `DisputeCase` with seller-scoped references, indexes, and validation rules.

---

## 3. Visual Design System

ParcelProof adheres to a refined logistics SaaS aesthetic:

| Token | Hex Value | Usage |
|---|---|---|
| **Primary Red** | `#DC161F` | Brand emblem, primary CTA buttons, active navigation indicator |
| **Red Hover** | `#B90F18` | Button hover and active states |
| **Sidebar Black** | `#17191D` | Navigation sidebar background, code blocks |
| **Main Background** | `#F5F6F8` | Application canvas background |
| **Cards** | `#FFFFFF` | Structured content cards and tables |
| **Primary Text** | `#202329` | High-contrast readable interface copy |
| **Secondary Text** | `#667085` | Subtitles, metadata, form labels |
| **Borders** | `#E5E7EB` | Clean structural dividing lines |
| **Success** | `#16805D` | Delivered status, SHA-256 verified badges |
| **Warning** | `#D97706` | In-transit indicators, notice alerts |
| **Error** | `#C62828` | Returned status, validation failures |

---

## 4. Local Installation & Setup (Windows)

### Prerequisites
- Node.js (v18 or higher)
- npm (v9 or higher)
- MongoDB Community Server (running on `mongodb://127.0.0.1:27017`) or a free MongoDB Atlas connection string.

### Step 1: Install Dependencies

From the project root:
```powershell
# Install both server and client packages
npm run install:all
```

Or install separately:
```powershell
cd server
npm install

cd ../client
npm install
```

### Step 2: Environment Configuration

The server environment file is located at `server/.env`. An example template is provided in `server/.env.example`:

```env
PORT=5000
NODE_ENV=development
MONGODB_URI=mongodb://127.0.0.1:27017/parcelproof
JWT_SECRET=parcelproof_super_secret_jwt_key_2026_secure
JWT_EXPIRES_IN=7d
CLIENT_URL=http://localhost:5173
UPLOAD_DIR=./storage/uploads
MAX_IMAGE_SIZE_MB=10
MAX_VIDEO_SIZE_MB=50
MAX_PDF_SIZE_MB=10
```

> **Note on Database Connection:**
> If MongoDB Server is installed locally on Windows, ensure the service is running (`net start MongoDB` or via `services.msc`). Alternatively, paste a MongoDB Atlas URI into `server/.env`. In development environments where local MongoDB is not yet started, the server automatically initializes an in-memory database fallback to ensure uninterrupted testing.

### Step 3: Run the Application

Start the backend server (runs on `http://localhost:5000`):
```powershell
npm run server
```

In a separate terminal, start the frontend client (runs on `http://localhost:5173`):
```powershell
npm run client
```

Open `http://localhost:5173` in your web browser.

### Step 4: Run the Flutter app

Install Flutter 3.13 or later and an Android/iOS device or emulator, then run:

```powershell
cd mobile
flutter pub get
flutter run
```

The Android emulator uses `http://10.0.2.2:5000/api` by default; the iOS simulator uses `http://127.0.0.1:5000/api`. For a physical device, open **Settings → API connection** in the app and enter the computer's LAN URL, for example `http://192.168.1.20:5000/api`. Use HTTPS for deployed environments.

### Development-only demo records

The optional seed command adds five parcels, five return audits, five dispute cases, and five synthetic PDF placeholders (20 records total) to the local demo seller. Every record and PDF is visibly marked **DEMO ONLY**; the PDFs are not real shipment evidence, and no existing data is updated or deleted. Seeding is disabled unless the API runs with both `NODE_ENV=development` and `PARCELPROOF_ENABLE_DEMO_SEED=1`, uses a loopback MongoDB URI (or the built-in local database), and receives an authenticated loopback request.

Start the API with the development seed gate enabled:

```powershell
$env:NODE_ENV = 'development'
$env:PARCELPROOF_ENABLE_DEMO_SEED = '1'
npm run server
```

In another PowerShell terminal, provide the current demo seller password for the one-shot local command. The password is not saved by the script:

```powershell
$env:NODE_ENV = 'development'
$env:PARCELPROOF_ENABLE_DEMO_SEED = '1'
$env:PARCELPROOF_DEMO_SEED_PASSWORD = 'your-local-demo-password'
npm --prefix server run seed:demo
```

The command is idempotent and only inserts missing marked records. It refuses to replace conflicting demo codes or files. Omit the seed environment variables from deployed environments; the seeder refuses non-local MongoDB hosts.

---

## 5. REST API Documentation

### Authentication Routes (`/api/auth`)
| Method | Endpoint | Description | Access |
|---|---|---|---|
| `POST` | `/api/auth/register` | Register new seller with shop details | Public (Rate-limited) |
| `POST` | `/api/auth/login` | Authenticate seller and obtain JWT | Public (Rate-limited) |
| `POST` | `/api/auth/logout` | Clear authenticated session | Private |
| `GET` | `/api/auth/me` | Fetch authenticated seller profile | Private |
| `PUT` | `/api/auth/profile` | Update seller and shop details | Private |
| `PUT` | `/api/auth/change-password` | Change account password | Private |

### Parcel Routes (`/api/parcels`)
| Method | Endpoint | Description | Access |
|---|---|---|---|
| `GET` | `/api/parcels` | List parcels (search, filter, pagination) | Private |
| `POST` | `/api/parcels` | Create new parcel record | Private |
| `GET` | `/api/parcels/:id` | Get parcel details & attached evidence | Private |
| `PUT` | `/api/parcels/:id` | Update parcel consignment metadata | Private |
| `PATCH` | `/api/parcels/:id/status` | Update status and log milestone | Private |
| `GET` | `/api/parcels/:id/history` | Retrieve chronological status history | Private |
| `GET` | `/api/parcels/:id/evidence` | Get evidence files for specific parcel | Private |
| `POST` | `/api/parcels/:id/evidence` | Upload evidence linked to parcel | Private |

### Evidence Routes (`/api/evidence`)
| Method | Endpoint | Description | Access |
|---|---|---|---|
| `GET` | `/api/evidence` | Search and filter evidence library | Private |
| `POST` | `/api/evidence` | Upload evidence file with SHA-256 hash | Private |
| `GET` | `/api/evidence/:id` | Retrieve single evidence metadata | Private |
| `GET` | `/api/evidence/:id/download` | Authorized media streaming & download | Private |
| `GET` | `/api/evidence/:id/verify` | Live server-side SHA-256 integrity check | Private |

### Dashboard Routes (`/api/dashboard`)
| Method | Endpoint | Description | Access |
|---|---|---|---|
| `GET` | `/api/dashboard/summary` | Real-time MongoDB aggregation metrics | Private |

### Return Audit Routes (`/api/returns`)
| Method | Endpoint | Description | Access |
|---|---|---|---|
| `GET` | `/api/returns` | List seller return audits | Private |
| `POST` | `/api/returns` | Create an audit for a seller-owned parcel | Private |
| `GET` | `/api/returns/:id` | Retrieve an audit | Private |
| `PUT` | `/api/returns/:id` | Update checklist, evidence, reason, or outcome | Private |
| `DELETE` | `/api/returns/:id` | Delete an audit | Private |

### Dispute Routes (`/api/disputes`)
| Method | Endpoint | Description | Access |
|---|---|---|---|
| `GET` | `/api/disputes` | List seller claim dossiers | Private |
| `POST` | `/api/disputes` | Create a claim dossier | Private |
| `GET` | `/api/disputes/:id` | Retrieve a dossier | Private |
| `PUT` | `/api/disputes/:id` | Update claim details, evidence, status, and timeline | Private |
| `DELETE` | `/api/disputes/:id` | Delete a dossier | Private |

### Report Routes (`/api/reports`)
| Method | Endpoint | Description | Access |
|---|---|---|---|
| `GET` | `/api/reports/summary` | Calculate seller metrics with optional date/courier filters | Private |
| `GET` | `/api/reports/parcels.csv` | Export filtered parcel records as CSV | Private |

---

## 6. Security & Data Protection

- **Password Storage**: Passwords are never stored in plain text; hashed using `bcryptjs` with salt factor 10. Password hashes are excluded from all API responses via Mongoose JSON transforms.
- **Private Repository Storage**: Uploaded files are saved to `server/storage/uploads/` and are never exposed via open static directories. Files can only be accessed via authenticated streaming endpoints enforcing seller ownership.
- **Tamper Evidence**: Every uploaded packing photo, video, or label is fingerprinted with an immutable SHA-256 cryptographic digest. Running the "Verify Integrity" action reads the stored binary from server disk and verifies that not a single byte has been altered.
- **NoSQL Injection & Object ID Safety**: Query parameters and IDs are validated through Mongoose schemas and strict ObjectId casting guards.

---

