package com.valkiric.valkiric_mobile.ui.auth

import androidx.arch.core.executor.testing.InstantTaskExecutorRule
import app.cash.turbine.test
import com.valkiric.valkiric_mobile.data.repository.AuthRepository
import com.valkiric.valkiric_mobile.model.User
import io.mockk.coEvery
import io.mockk.coVerify
import io.mockk.mockk
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class AuthViewModelTest {

    @get:Rule
    val instantTaskExecutorRule = InstantTaskExecutorRule()

    private val testDispatcher = StandardTestDispatcher()
    private val repository: AuthRepository = mockk()
    private lateinit var viewModel: AuthViewModel

    @Before
    fun setUp() {
        Dispatchers.setMain(testDispatcher)
        viewModel = AuthViewModel(repository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    // =========================================================================
    // 1. CASO VÁLIDO (Éxito en la operación)
    // =========================================================================
    @Test
    fun `login con credenciales validas emite Success con datos del usuario`() = runTest {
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

        // Act & Assert
        viewModel.uiState.test {
            // Estado inicial debe ser Idle
            assertEquals(LoginUiState.Idle, awaitItem())

            viewModel.login(validEmail, validPassword)

            // Emitir estado Loading
            assertEquals(LoginUiState.Loading, awaitItem())

            // Emitir estado final Success
            val successState = awaitItem()
            assertTrue(successState is LoginUiState.Success)
            assertEquals(expectedUser, (successState as LoginUiState.Success).user)

            cancelAndIgnoreRemainingEvents()
        }

        coVerify(exactly = 1) { repository.login(validEmail, validPassword) }
    }

    // =========================================================================
    // 2. CASO LÍMITE (Datos vacíos o sin formato válido)
    // =========================================================================
    @Test
    fun `login con correo o contrasena vacia emite ValidationError sin llamar al repositorio`() = runTest {
        // Arrange
        val emptyEmail = "   "
        val emptyPassword = ""

        // Act & Assert
        viewModel.uiState.test {
            assertEquals(LoginUiState.Idle, awaitItem())

            viewModel.login(emptyEmail, emptyPassword)

            val errorState = awaitItem()
            assertTrue(errorState is LoginUiState.ValidationError)
            assertEquals("Los campos no pueden estar vacíos", (errorState as LoginUiState.ValidationError).message)

            cancelAndIgnoreRemainingEvents()
        }

        // Verifica que NO se invocó el repositorio al fallar la validación local
        coVerify(exactly = 0) { repository.login(any(), any()) }
    }

    // =========================================================================
    // 3. CASO INVÁLIDO O DE ERROR (Excepción de red o credenciales incorrectas)
    // =========================================================================
    @Test
    fun `login cuando el repositorio retorna excepcion de red emite Error`() = runTest {
        // Arrange
        val email = "usuario@valkiric.com"
        val password = "wrongPassword"
        val networkErrorMessage = "Error de red al conectar con el servidor: Connection refused"

        coEvery { repository.login(email, password) } returns Result.failure(Exception(networkErrorMessage))

        // Act & Assert
        viewModel.uiState.test {
            assertEquals(LoginUiState.Idle, awaitItem())

            viewModel.login(email, password)

            assertEquals(LoginUiState.Loading, awaitItem())

            val errorState = awaitItem()
            assertTrue(errorState is LoginUiState.Error)
            assertEquals(networkErrorMessage, (errorState as LoginUiState.Error).message)

            cancelAndIgnoreRemainingEvents()
        }

        coVerify(exactly = 1) { repository.login(email, password) }
    }
}
