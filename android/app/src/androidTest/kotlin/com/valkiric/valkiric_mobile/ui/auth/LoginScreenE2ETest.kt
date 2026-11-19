package com.valkiric.valkiric_mobile.ui.auth

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.valkiric.valkiric_mobile.data.repository.AuthRepository
import com.valkiric.valkiric_mobile.model.User
import io.mockk.coEvery
import io.mockk.mockk
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class LoginScreenE2ETest {

    @get:Rule
    val composeTestRule = createComposeRule()

    private val repository: AuthRepository = mockk()

    @Test
    fun e2e_loginFlow_userTypesCredentials_clicksButton_and_verifiesWelcomeMessage() {
        // Arrange
        val validEmail = "admin@gmail.com"
        val validPassword = "admin123"
        val expectedUser = User(
            id = 1,
            name = "Administrador Valkiric",
            email = validEmail,
            role = "admin"
        )

        coEvery { repository.login(validEmail, validPassword) } returns Result.success(expectedUser)

        val viewModel = AuthViewModel(repository)

        // Act 1: Abrir la pantalla de inicio de sesión
        composeTestRule.setContent {
            LoginScreen(viewModel = viewModel)
        }

        // Act 2: Simular usuario escribiendo correo en el campo 'emailInput'
        composeTestRule
            .onNodeWithTag("emailInput")
            .performTextInput(validEmail)

        // Act 3: Simular usuario escribiendo contraseña en el campo 'passwordInput'
        composeTestRule
            .onNodeWithTag("passwordInput")
            .performTextInput(validPassword)

        // Act 4: Simular usuario presionando el botón 'loginButton'
        composeTestRule
            .onNodeWithTag("loginButton")
            .performClick()

        // Assert: Verificar que aparece el mensaje de bienvenida esperado en pantalla
        composeTestRule
            .onNodeWithTag("welcomeMessage")
            .assertIsDisplayed()
            .assertTextEquals("Bienvenido, Administrador Valkiric")
    }
}
