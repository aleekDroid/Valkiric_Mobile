package com.valkiric.valkiric_mobile.data.repository

import androidx.test.ext.junit.runners.AndroidJUnit4
import com.valkiric.valkiric_mobile.data.remote.AdminApiService
import com.valkiric.valkiric_mobile.model.ProductRequest
import io.mockk.mockk
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class AdminRepositoryIntegrationTest {

    private lateinit var mockAdminApiService: AdminApiService
    private lateinit var repository: AdminRepository

    @Before
    fun setUp() {
        mockAdminApiService = mockk(relaxed = true)
        repository = AdminRepository(mockAdminApiService)
    }

    // 1. FLUJO CORRECTO: Adición de producto e incremento en el catálogo
    @Test
    fun addProduct_increasesCatalogCount_and_retrievesNewProduct() = runBlocking {
        val initialProducts = repository.getProducts().getOrNull() ?: emptyList()
        val initialCount = initialProducts.size

        val newProduct = ProductRequest(
            id = "BCAA",
            name = "Aminoácidos BCAA Valhalla 300g",
            category = "Recuperación",
            price = 480.0,
            discount = 5,
            description = "BCAA 2:1:1 para síntesis proteica.",
            inStock = true
        )

        val addResult = repository.addProduct(newProduct)
        assertTrue("El resultado de agregar producto debe ser exitoso", addResult.isSuccess)

        val updatedProducts = repository.getProducts().getOrNull() ?: emptyList()
        assertEquals(initialCount + 1, updatedProducts.size)

        val added = updatedProducts.find { it.id == "BCAA" }
        assertNotNull("El producto 'BCAA' debe existir en el catálogo actualizado", added)
        assertEquals("Aminoácidos BCAA Valhalla 300g", added?.name)
    }

    // 2. MANEJO DE ERROR / CASO LÍMITE: Inserción de producto con ID duplicado
    @Test
    fun addProduct_withDuplicateId_returnsFailureResult() = runBlocking {
        val duplicateProduct = ProductRequest(
            id = "CREATINA", // ID existente en catálogo inicial
            name = "Creatina Duplicada",
            category = "Fuerza",
            price = 600.0,
            discount = 0,
            description = "Prueba duplicado",
            inStock = true
        )

        val result = repository.addProduct(duplicateProduct)
        assertTrue("Debe retornar failure al intentar insertar un ID duplicado", result.isFailure)
        assertEquals("Ya existe un producto con el código CREATINA", result.exceptionOrNull()?.message)
    }
}
