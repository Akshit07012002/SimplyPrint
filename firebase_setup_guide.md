# Firebase Setup Guide for Simply Print

## ✅ Completed Steps
- [x] Firebase project created: `simply-print-logistics`
- [x] Flutter app configured with Firebase
- [x] Dependencies installed
- [x] Firebase configuration file generated

## 🔥 Next Steps - Firebase Console Setup

### 1. Enable Authentication
1. Go to [Firebase Console](https://console.firebase.google.com/project/simply-print-logistics)
2. Click **Authentication** in the left sidebar
3. Click **Get started**
4. Go to **Sign-in method** tab
5. Enable **Email/Password** provider
6. Click **Save**

### 2. Create Firestore Database
1. Click **Firestore Database** in the left sidebar
2. Click **Create database**
3. Choose **Start in test mode** (we'll add security rules later)
4. Select location: **us-central1** (or closest to your users)
5. Click **Done**

### 3. Create Demo Users
1. Go to **Authentication** → **Users** tab
2. Click **Add user**
3. Create Admin user:
   - Email: `admin@simplyprint.com`
   - Password: `admin123`
4. Create Employee user:
   - Email: `employee@simplyprint.com`
   - Password: `employee123`

### 4. Add User Data to Firestore
1. Go to **Firestore Database**
2. Click **Start collection**
3. Collection ID: `users`
4. Add Admin document:
   - Document ID: [Use the UID from Authentication]
   - Fields:
     ```
     uid: [Admin UID]
     email: admin@simplyprint.com
     name: Admin User
     role: admin
     isActive: true
     createdAt: [Current timestamp]
     ```
5. Add Employee document:
   - Document ID: [Use the UID from Authentication]
   - Fields:
     ```
     uid: [Employee UID]
     email: employee@simplyprint.com
     name: Employee User
     role: employee
     isActive: true
     createdAt: [Current timestamp]
     ```

### 5. Set Up Firestore Security Rules
1. Go to **Firestore Database** → **Rules** tab
2. Replace the rules with:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
      // Admins can read all users
      allow read: if request.auth != null && 
        exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Sticker logs
    match /stickers/{stickerId} {
      // Users can create their own sticker logs
      allow create: if request.auth != null && 
        request.resource.data.userId == request.auth.uid;
      
      // Users can read their own sticker logs
      allow read: if request.auth != null && 
        resource.data.userId == request.auth.uid;
      
      // Admins can read all sticker logs
      allow read: if request.auth != null && 
        exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
      
      // Users can update their own sticker logs (for print status)
      allow update: if request.auth != null && 
        resource.data.userId == request.auth.uid;
    }
  }
}
```
3. Click **Publish**

## 🚀 Test the Setup
After completing the above steps, you can test the app:

1. Run the app: `flutter run`
2. Try logging in with:
   - Admin: `admin@simplyprint.com` / `admin123`
   - Employee: `employee@simplyprint.com` / `employee123`
3. Generate some stickers to test logging
4. Check Firestore to see the logged data

## 📊 Firebase Project Details
- **Project ID**: `simply-print-logistics`
- **Project URL**: https://console.firebase.google.com/project/simply-print-logistics
- **Authentication**: Email/Password enabled
- **Database**: Firestore in test mode
- **Platforms**: Android, iOS, macOS, Web, Windows

## 🔧 Troubleshooting
If you encounter issues:
1. Check Firebase Console for any error messages
2. Verify user roles in Firestore
3. Check authentication status in Firebase Console
4. Review security rules for any permission issues
