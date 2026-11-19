package com.valkiric.valkiric_mobile.ui.admin

import androidx.arch.core.executor.testing.InstantTaskExecutorRule
import app.cash.turbine.test
import com.valkiric.valkiric_mobile.data.repository.AdminRepository
import com.valkiric.valkiric_mobile.model.AdminMetrics
import com.valkiric.valkiric_mobile.model.ProductRequest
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
class AdminViewModelTest {

    @get:Rule
    val instantTaskExecutorRule = InstantTaskExecutorRule()

    private val testDispatcher = StandardTestDispatcher()
    private val adminRepository: AdminRepository = mockk()

    @Before
    fun setUp() {
        Dispatchers.setMain(testDispatcher)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    // 1. CASO DENEGADO: Usuario no administrador intenta acceder
    @Test
    fun `checkAccessAndLoad con usuario client emite AccessDenied`() = runTest {
        val clientUser = User(id = 2, name = "Cliente Normal", email = "cliente@gmail.com", role = "client")
        val viewModel = AdminViewModel(adminRepository, clientUser)

        viewModel.uiState.test {
            val state = awaitItem()
            assertTrue(state is AdminUiState.AccessDenied)
            assertEquals("Acceso restringido: Se requieren permisos de Administrador", (state as AdminUiState.AccessDenied).message)

            cancelAndIgnoreRemainingEvents()
        }

        coVerify(exactly = 0) { adminRepository.getMetrics() }
    }

    // 2. CASO VÁLIDO: Administrador carga el dashboard exitosamente
    @Test
    fun `loadDashboard con administrador emite Success con metricas y productos`() = runTest {
        val adminUser = User(id = 1, name = "Admin Valkiric", email = "admin@gmail.com", role = "admin")
        val expectedMetrics = AdminMetrics(totalSales = 12500.0, totalOrders = 15, outOfStockCount = 1)
        val expectedProducts = listOf(
            ProductRequest("CREATINA", "Creatina Monohidratada", "Fuerza", 650.0, 10, "Pura", true)
        )

        coEvery { adminRepository.getMetrics() } returns Result.success(expectedMetrics)
        coEvery { adminRepository.getProducts() } returns Result.success(expectedProducts)

        val viewModel = AdminViewModel(adminRepository, adminUser)

        viewModel.uiState.test {
            // Primer estado emitido al inicializar
            val successState = awaitItem()
            assertTrue(successState is AdminUiState.Success)
            val state = successState as AdminUiState.Success
            assertEquals(expectedMetrics, state.metrics)
            assertEquals(1, state.products.size)

            cancelAndIgnoreRemainingEvents()
        }
    }

    // 3. CASO LÍMITE: Agregar producto con precio inválido o menor igual a cero
    @Test
    fun `addProduct con precio invalido no llama al repositorio y muestra mensaje de error`() = runTest {
        val adminUser = User(id = 1, name = "Admin Valkiric", email = "admin@gmail.com", role = "admin")
        val expectedMetrics = AdminMetrics(totalSales = 12500.0, totalOrders = 15, outOfStockCount = 1)

        coEvery { adminRepository.getMetrics() } returns Result.success(expectedMetrics)
        coEvery { adminRepository.getProducts() } returns Result.success(emptyList())

        val viewModel = AdminViewModel(adminRepository, adminUser)

        viewModel.uiState.test {
            awaitItem() // Success inicial

            viewModel.addProduct("BCAA", "Aminoacidos BCAA", "Recuperación", "-50", "0", "BCAA 2:1:1")

            val updatedState = awaitItem() as AdminUiState.Success
            assertEquals("Error: El precio debe ser un número mayor a 0", updatedState.message)

            cancelAndIgnoreRemainingEvents()
        }

        coVerify(exactly = 0) { adminRepository.addProduct(any()) }
    }
}
