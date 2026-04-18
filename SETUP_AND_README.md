# Askify — README & Setup

Askify is a SwiftUI + Firebase (Auth + Firestore) community Q&A app.

## ✨ Key Features (Current)

- **Auth**: Email/password sign up + log in + forgot password
- **Question feed**: New, Top, and **Following** feeds + pagination
- **Top News**: “Top News” feed with **Tech** (Hacker News) + **General** (Reddit World News)
- **Posting**: Create questions with optional tags (up to 5)
- **Search**: Built-in search UI that filters loaded items (questions/tags/users)
- **Threaded answers**: Nested replies rendered as a comment tree
- **Voting**: Upvote/downvote questions and comments (transaction-based)
- **Profiles**: View profiles, **edit your username + bio**, and see karma
- **Follow system**: Follow/unfollow users + followers/following lists
- **In-app notifications**: New answer, reply, and new follower notifications + unread badge
- **Theme**: Light/Dark/System appearance toggle

## 📋 Step-by-Step Setup Guide

### 1. Xcode Project Settings

Your existing Xcode project is already set up. You need to:

1. **Update Deployment Target**: In Xcode, select the **Askify** target → **General** tab → set the deployment target to **iOS 17.0+** (or whatever minimum you want to support).

2. **Update Device Target**: In the scheme dropdown at the top of Xcode, choose any recent iPhone simulator.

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
3. (Optional) **Storage** → Get started (not used in the current app)

### 4. Paste Firestore Security Rules

1. Firebase Console → Firestore Database → **Rules** tab
2. Replace everything with the contents of `firestore.rules` in this project
3. Click **Publish**

These rules support the current app features:
- `/users/{userId}` profiles + follower/following counts
- `/users/{userId}/followers` and `/users/{userId}/following`
- `/users/{userId}/notifications` for in-app notifications
- `/questions/{questionId}` and `/questions/{questionId}/comments/{commentId}`
- `/users/{userId}/comments` mirrored comment docs for fast profile loading
- `/votes/{voteId}` for votes

### 5. Firestore Indexes (Usually Not Needed)

This project mostly uses **single-field** queries (for example, ordering by `createdAt` / `upvoteCount`). Firestore indexes these automatically.

If Firestore ever needs a composite index, the Firebase console will show a direct link to create it when a query fails.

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

## 🗃 Firestore Data Model (Collections)

High-level structure used by the app:

- `users/{userId}`
  - fields: `email`, `username`, `bio?`, `createdAt`, `karma`, `followerCount`, `followingCount`
  - `followers/{followerId}`: `{ userId, username, createdAt }`
  - `following/{followingUserId}`: `{ userId, username, createdAt }`
  - `notifications/{notificationId}`: `{ recipientId, actorId, actorUsername, type, isRead, createdAt, questionId?, commentId? }`
  - `comments/{commentId}` (mirror): `{ questionId, parentCommentId?, authorId, authorUsername, body, createdAt, ... }`
- `questions/{questionId}`
  - fields: `authorId`, `authorUsername`, `title`, `body`, `tags[]`, `createdAt`, `updatedAt?`, `upvoteCount`, `downvoteCount`, `commentCount`
  - `comments/{commentId}`: same comment shape as mirror docs
- `votes/{userId}_{targetId}`
  - fields: `userId`, `targetId`, `targetType`, `value`

## 🏗 Project Structure

```
Askify/
  AskifyApp.swift              ← App entry point
  ContentView.swift            ← Root view (auth check)
  
  Models/
    AppUser.swift              ← User data model
    AppNotification.swift      ← In-app notification model
    Question.swift             ← Question data model
    Comment.swift              ← Comment model + tree builder
    NewsArticle.swift          ← Top News model
    Vote.swift                 ← Vote model + target enum
  
  Services/
    AuthService.swift          ← Firebase Auth (async/await)
    UserService.swift          ← Firestore user CRUD
    QuestionService.swift      ← Paginated question queries
    CommentService.swift       ← Comment CRUD
    VoteService.swift          ← Transaction-based voting
    NotificationService.swift  ← In-app notifications
    NewsService.swift          ← Top News sources (HN + Reddit)
    DebugSeedService.swift     ← Demo data seeding (DEBUG only)
  
  ViewModels/
    AuthViewModel.swift        ← Auth state (EnvironmentObject)
    FeedViewModel.swift        ← Paginated feed + sorting
    QuestionDetailViewModel.swift
    ComposeQuestionViewModel.swift
    ProfileViewModel.swift
    NotificationsViewModel.swift
  
  Views/
    MainTabView.swift          ← Tab navigation
    Auth/
      LoginView.swift
      SignUpView.swift
      ForgotPasswordView.swift
      AuthFlowView.swift
    Feed/
      FeedView.swift
      NewsRowView.swift
      QuestionRowView.swift
      TagQuestionsView.swift
    Notifications/
      NotificationsView.swift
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

### Top News Notes

The **Top News** feed fetches from public endpoints:
- Tech: Hacker News (Algolia API)
- General: Reddit `/r/worldnews` top posts

If either source is rate-limited or blocked on your network, the app will show an empty/error state for Top News while the Q&A features continue to work.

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
2. **No push notifications (FCM)** — notifications are in-app only (badge + list).
3. **No reporting/moderation** — No ability to flag inappropriate content.
4. **Feed is not real-time** — uses pull-to-refresh/pagination (notifications unread badge uses a snapshot listener).
5. **Cascading deletes are client-side** — deleting a question deletes its comments in a batch write; a Cloud Function would be more reliable at scale.
6. **Search is local** — the search bar filters only the currently loaded questions.
7. **No offline UX** — Firestore has persistence, but the UI doesn’t explicitly handle offline mode.

---

## 🔮 Next Steps (Future Features)

### Phase 3: Enhanced UX
- [ ] Real-time listeners on the feed (Firestore snapshots)
- [ ] Server-backed search (Algolia / Typesense / Firebase Extensions)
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
