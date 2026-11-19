package com.valkiric.valkiric_mobile.ui.admin

import androidx.compose.ui.test.*
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.valkiric.valkiric_mobile.data.repository.AdminRepository
import com.valkiric.valkiric_mobile.model.User
import io.mockk.mockk
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class AdminScreenE2ETest {

    @get:Rule
    val composeTestRule = createComposeRule()

    private val mockAdminApiService = mockk<com.valkiric.valkiric_mobile.data.remote.AdminApiService>(relaxed = true)

    @Test
    fun e2e_adminFlow_adminOpensDashboard_viewsMetrics_and_addsNewProduct() {
        // Arrange
        val adminUser = User(id = 1, name = "Administrador Valkiric", email = "admin@gmail.com", role = "admin")
        val adminRepository = AdminRepository(mockAdminApiService)
        val viewModel = AdminViewModel(adminRepository, adminUser)

        // Act 1: Abrir Dashboard Admin en pantalla
        composeTestRule.setContent {
            AdminDashboardScreen(viewModel = viewModel)
        }

        // Assert 1: Verificar presencia de título y tarjetas de métricas
        composeTestRule
            .onNodeWithTag("adminDashboardTitle")
            .assertIsDisplayed()

        composeTestRule
            .onNodeWithTag("salesCard")
            .assertIsDisplayed()

        // Act 2: Presionar botón flotante '+ Nuevo'
        composeTestRule
            .onNodeWithTag("newProductFab")
            .performClick()

        // Act 3: Llenar formulario en el diálogo modal
        composeTestRule
            .onNodeWithTag("idInput")
            .performTextInput("VITC")

        composeTestRule
            .onNodeWithTag("nameInput")
            .performTextInput("Vitamina C 1000mg")

        composeTestRule
            .onNodeWithTag("categoryInput")
            .performTextInput("Salud")

        composeTestRule
            .onNodeWithTag("priceInput")
            .performTextInput("320")

        // Act 4: Presionar guardar
        composeTestRule
            .onNodeWithTag("saveProductButton")
            .performClick()

        // Assert 2: Verificar que el nuevo producto 'productCard_VITC' aparece en la lista de inventario
        composeTestRule
            .onNodeWithTag("productCard_VITC")
            .assertIsDisplayed()
    }
}
