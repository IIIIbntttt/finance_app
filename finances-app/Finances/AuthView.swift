import SwiftUI

struct AuthView: View {
    @EnvironmentObject var state: AppState
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("Финансы").font(.largeTitle).bold()

            TextField("Почта", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            SecureField("Пароль (минимум 6 символов)", text: $password)
                .textFieldStyle(.roundedBorder)

            if let e = state.errorMessage {
                Text(e).foregroundStyle(.red).font(.footnote)
            }

            Button(isSignUp ? "Создать аккаунт" : "Войти") {
                Task {
                    if isSignUp {
                        await state.signUp(email: email, password: password)
                    } else {
                        await state.signIn(email: email, password: password)
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(state.loading || email.isEmpty || password.count < 6)

            Button(isSignUp ? "У меня уже есть аккаунт" : "Зарегистрироваться") {
                isSignUp.toggle()
                state.errorMessage = nil
            }
            .font(.footnote)

            if state.loading { ProgressView() }
            Spacer()
        }
        .padding()
    }
}
