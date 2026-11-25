# Feature 1: Sign Up with NYU Email

## User Stories

### User Story 1: Create an Account

As a new NYU student, I want to sign up using my NYU email address so that I can create an account and access the platform.

**Acceptance Criteria**
- A student can register using a valid @nyu.edu email address and password.
- After registration, the student reaches a dashboard that shows campus approval is pending.
- The selected campus is a request. An administrator must approve it before the student can use campus features or receive an API token.
- NYU email addresses entered with uppercase letters are accepted and stored in lowercase.

### User Story 2: Handle Registration Errors

As a new user, I want to see clear error messages when my registration fails so that I can correct the information and try again.

**Acceptance Criteria**
- If the email field is empty, the user sees an error message.
- If the password field is empty, the user sees an error message.
- If the email is already registered, the user sees an error explaining that the account already exists.

### User Story 3: Restrict Registration to NYU Users

As a platform administrator, I want only valid NYU email addresses to be accepted during registration so that access is limited to eligible NYU users.

**Acceptance Criteria**
- Email addresses from other providers, such as Gmail, are rejected.
- An email such as student@nyu.edu.fake.com is rejected because it does not belong to the NYU email domain.
- If registration fails because of an invalid email domain, no account is created.

## MVC Design Outline

### Models
- The Student model will store student information, including name, NYU email address, and account credentials.
- The email must be present, unique, and belong to the @nyu.edu domain.
- Email addresses will be converted to lowercase before saving.
- Passwords will be stored securely using a password digest instead of plain text.

### Views
- A signup page with fields for the student's NYU email address and password.
- A signup button to submit the registration form.
- Error messages when registration information is invalid.
- A dashboard that explains when campus features become available.

### Controllers
- A registration controller will handle new account registration.
- The new action will display the signup form.
- The create action will validate the information and create an account without campus access.
- If registration fails, the form will show the appropriate error messages.

## Out of Scope
- Login and logout functionality will be handled in Feature 2.
- Profile management will be handled in Feature 3.
