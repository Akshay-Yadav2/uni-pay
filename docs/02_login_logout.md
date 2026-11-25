# Feature 2: Log In and Log Out

## User Stories

### User Story 1: Log In to an Account

As a registered NYU student, I want to log in using my email and password so that I can securely access my account.

**Acceptance Criteria**
- A registered student can log in with the correct NYU email and password.
- After successfully logging in, the student is redirected to the dashboard.
- The student remains logged in while moving between pages until they log out or their session expires.

### User Story 2: Handle Invalid Login Attempts

As a registered student, I want to receive an error message when my login fails so that I can correct my information and try again.

**Acceptance Criteria**
- Entering an incorrect password displays an error message.
- Entering an email that is not registered displays a generic invalid credentials message.
- Leaving the email or password field empty prevents login and displays an appropriate error.

### User Story 3: Log Out Securely

As a logged-in student, I want to log out of my account so that other people cannot access my personal information.

**Acceptance Criteria**
- A logged-in student can select Log out to end their session.
- After logging out, the student is redirected to the login page.
- Trying to access a protected page after logging out redirects the student back to the login page.

## MVC Design Outline

### Models
- The Student model will store account information, including the NYU email and securely stored password credentials.
- Password authentication will verify the submitted credentials without exposing stored password data.
- Session information will be used to keep track of the logged-in student.

### Views
- A login page with fields for email and password.
- A Log in button to submit the credentials.
- Error messages for invalid login attempts.
- A Log out option for signed-in users.
- A dashboard page accessible after login.

### Controllers
- A SessionsController will handle login and logout.
- The new action will display the login form.
- The create action will verify the credentials and start a session.
- The destroy action will end the session and redirect the user to the login page.
- Protected pages will require authentication before allowing access.

## Out of Scope
- Creating a new account is covered in Feature 1.
- Editing personal information is covered in Feature 3.

## API behavior

The API issues a JWT after an approved student signs in. API logout increments the user's token version, so all JWTs issued before that logout stop working on every device. Browser logout continues to end only the browser session.
