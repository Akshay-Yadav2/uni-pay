
# Feature 3: Manage Personal Profile

## User Stories

### User Story 1: View Personal Profile

As a logged-in NYU student, I want to view my personal profile so that I can check my account information.

Acceptance Criteria:
1. A logged-in student can open their profile page.
2. The profile page displays the student's name and NYU email address.
3. A student who is not logged in is redirected to the login page when trying to access the profile.

### User Story 2: Edit Personal Information

As a logged-in NYU student, I want to update my personal information so that my profile stays accurate.

Acceptance Criteria:
1. A logged-in student can change their display name and save it.
2. The updated display name appears on the profile page after saving.
3. Submitting a blank display name shows an error and does not save the change.
4. A student cannot edit another student's profile.

### User Story 3: Change Account Password

As a logged-in NYU student, I want to change my password so that I can keep my account secure.

Acceptance Criteria:
1. A student can change their password by entering their current password and a valid new password.
2. Entering an incorrect current password shows an error and keeps the existing password unchanged.
3. Leaving the new password blank shows a validation error.
4. After changing the password, the student can log in using the new password.

## MVC Design Outline

### Model
- Student stores the student's name, NYU email address, and securely hashed password.
- Model validations prevent blank display names and invalid password updates.
- Password changes require verification of the current password.

### View
- Profile page displays the student's name and email.
- Edit profile form allows changes to the display name.
- Change password form contains current password, new password, and a save button.
- Success and error messages inform the student of the result.

### Controller
- ProfilesController#show displays the logged-in student's profile.
- ProfilesController#edit shows the edit form.
- ProfilesController#update saves valid profile changes.
- PasswordsController#update verifies the current password and updates it securely.
- Authentication and authorization prevent unauthorized profile access.

## Out of Scope

- Creating a new account (Feature 1).
- Logging in and logging out (Feature 2).
- Uploading profile photos.
- Deleting student accounts.
