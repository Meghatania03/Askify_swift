# Askify — Setup Guide & README

## 📋 Step-by-Step Setup Guide

### 1. Xcode Project Settings

Your existing Xcode project is already set up. You need to:

1. **Update Deployment Target**: In Xcode, select the **Askify** target → **General** tab → set **Minimum Deployments** to **iOS 17.0** (or higher). Since you mentioned iOS 26, set it to whatever your Xcode version supports as the latest.

2. **Update Device Target**: In the scheme dropdown at the top of Xcode, choose your simulator (iPhone 17 or latest available).

### 2. Firebase Project Setup

If you haven't already done this (you have, since the project already has Firebase):

1. Go to [console.firebase.google.com](https://console.firebase.google.com)
2. Create a new project (or use your existing one)
3. Add an iOS app with your bundle ID (check in Xcode → target → General → Bundle Identifier)
4. Download `GoogleService-Info.plist` and drag it into the Askify folder in Xcode
5. Make sure "Copy items if needed" is checked

### 3. Enable Firebase Services

In the Firebase Console:

1. **Authentication** → Sign-in method → Enable **Email/Password**
2. **Firestore Database** → Create database → Start in **test mode** (we'll add rules next)
3. **Storage** → Get started (for future image uploads — not used yet)

### 4. Paste Firestore Security Rules

1. Firebase Console → Firestore Database → **Rules** tab
2. Replace everything with the contents of `firestore.rules` in this project
3. Click **Publish**

### 5. Create Firestore Composite Indexes

Firebase will automatically prompt you to create indexes when queries fail, but you can set them up proactively:

1. Firebase Console → Firestore Database → **Indexes** tab → **Composite** tab
2. Create these indexes:

| Collection    | Fields                              | Query scope   |
|---------------|-------------------------------------|---------------|
| `questions`   | `createdAt` DESC                    | Collection    |
| `questions`   | `upvoteCount` DESC                  | Collection    |
| `questions`   | `authorId` ASC, `createdAt` DESC    | Collection    |
| `comments`    | `createdAt` ASC                     | Collection    |
| `comments`    | `authorId` ASC, `createdAt` DESC    | Collection Group |

**Note**: The collection group index for `comments` is needed because the Profile tab queries comments across all questions.

### 6. Swift Package Manager (Firebase SDK)

Your project already has the Firebase SPM packages. If you need to re-add them:

1. Xcode → File → Add Package Dependencies
2. URL: `https://github.com/firebase/firebase-ios-sdk`
3. Select these product libraries:
   - **FirebaseAuth**
   - **FirebaseFirestore**
   - **FirebaseFirestoreSwift**
   - **FirebaseStorage** (for future use)
   - **FirebaseAnalytics** (optional)

### 7. Add New Files to Xcode Project

**IMPORTANT**: After creating all the new files, you must add them to the Xcode project:

1. **Remove old files** from the Xcode project (right-click → Delete → **Remove Reference**, NOT Move to Trash):
   - `AuthService.swift` (the one in the root Askify/ folder)
   - `AuthViewModel.swift` (the one in the root Askify/ folder)
   - `AuthView.swift`
   - `HomeView.swift`

2. **Add new folders** to Xcode: Right-click the **Askify** group in Xcode → **Add Files to "Askify"** → select each folder:
   - `Models/`
   - `Services/`
   - `ViewModels/`
   - `Views/`
   - `Utilities/`
   
   Make sure "Create groups" is selected (not "Create folder references").

---

## 🏗 Project Structure

```
Askify/
  AskifyApp.swift              ← App entry point
  ContentView.swift            ← Root view (auth check)
  
  Models/
    AppUser.swift              ← User data model
    Question.swift             ← Question data model
    Comment.swift              ← Comment model + tree builder
    Vote.swift                 ← Vote model + target enum
  
  Services/
    AuthService.swift          ← Firebase Auth (async/await)
    UserService.swift          ← Firestore user CRUD
    QuestionService.swift      ← Paginated question queries
    CommentService.swift       ← Comment CRUD
    VoteService.swift          ← Transaction-based voting
  
  ViewModels/
    AuthViewModel.swift        ← Auth state (EnvironmentObject)
    FeedViewModel.swift        ← Paginated feed + sorting
    QuestionDetailViewModel.swift
    ComposeQuestionViewModel.swift
    ProfileViewModel.swift
  
  Views/
    MainTabView.swift          ← Tab navigation
    Auth/
      LoginView.swift
      SignUpView.swift
      ForgotPasswordView.swift
      AuthFlowView.swift
    Feed/
      FeedView.swift
      QuestionRowView.swift
    Question/
      QuestionDetailView.swift
      CommentRowView.swift
      CommentComposerView.swift
    Compose/
      ComposeQuestionView.swift
    Profile/
      ProfileView.swift
    Shared/
      VoteControlView.swift
      LoadingView.swift
      ErrorView.swift
      EmptyStateView.swift
  
  Utilities/
    AppTheme.swift             ← Colors, gradients, modifiers
    Date+Relative.swift        ← "3h ago" formatting
    String+Validation.swift    ← Username/email validation
    Logger.swift               ← os.Logger wrapper
```

---

## 🚀 How to Run

1. Open `Askify.xcodeproj` in Xcode
2. Make sure the new files are added to the project (see step 7 above)
3. Select an iPhone simulator (iPhone 15 Pro or later recommended)
4. Press `Cmd + R` to build and run
5. Create an account with email, password, and a username
6. Start posting questions and answers!

---

## 🌗 Dark Mode / Light Mode

The app includes a manual appearance toggle in the **Profile** tab:
- **System**: Follows your device's appearance setting
- **Light**: Forces light mode
- **Dark**: Forces dark mode

All colors are adaptive — cards, backgrounds, text, and vote controls look great in both modes.

---

## ⚠️ Known Limitations

1. **No image uploads** — Firebase Storage is set up but not used yet.
2. **No push notifications** — Users aren't notified of new answers or votes.
3. **No search** — There's no way to search questions by keyword yet.
4. **No reporting/moderation** — No ability to flag inappropriate content.
5. **No real-time updates** — The feed uses pull-to-refresh, not live Firestore listeners.
6. **Cascading deletes are client-side** — Deleting a question deletes its comments in a batch write. A Cloud Function would be more reliable at scale.
7. **"Hot" sort is client-side only** — It sorts the current page by hot score, not globally.
8. **Collection group index required** — The Profile tab's "My Comments" requires a collection group index on `comments` (see setup guide).
9. **No offline support** — Firestore has offline persistence by default, but the app doesn't explicitly handle offline states.
10. **No user profile editing** — Username can't be changed after signup.

---

## 🔮 Next Steps (Future Features)

### Phase 3: Enhanced UX
- [ ] Real-time listeners on the feed (Firestore snapshots)
- [ ] Full-text search using Algolia or Firebase Extensions
- [ ] User profile pages (tap username to see their posts)
- [ ] Bookmarks / saved questions
- [ ] Share question via URL / deep links

### Phase 4: Social & Media
- [ ] Image uploads on questions (Firebase Storage)
- [ ] Push notifications (Firebase Cloud Messaging)
- [ ] User avatars (profile pictures)
- [ ] @mentions in comments
- [ ] Rich text / markdown in question bodies

### Phase 5: Scale & Moderation
- [ ] Cloud Functions for cascading deletes, karma recalculation
- [ ] Content reporting and admin moderation panel
- [ ] Rate limiting on posts
- [ ] Email verification requirement
- [ ] Server-side "Hot" scoring with scheduled Cloud Functions
