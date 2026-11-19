package com.valkiric.valkiric_mobile.data.repository

import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.valkiric.valkiric_mobile.data.local.AppDatabase
import com.valkiric.valkiric_mobile.data.local.UserDao
import com.valkiric.valkiric_mobile.data.remote.AuthApiService
import com.valkiric.valkiric_mobile.model.User
import io.mockk.mockk
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class AuthRepositoryIntegrationTest {

    private lateinit var database: AppDatabase
    private lateinit var userDao: UserDao
    private lateinit var mockApiService: AuthApiService
    private lateinit var repository: AuthRepository

    @Before
    fun setUp() {
        // Base de datos Room en memoria real para pruebas de integración
        database = Room.inMemoryDatabaseBuilder(
            ApplicationProvider.getApplicationContext(),
            AppDatabase::class.java
        ).allowMainThreadQueries().build()

        userDao = database.userDao()
        mockApiService = mockk(relaxed = true)
        repository = AuthRepository(mockApiService, userDao)
    }

    @After
    fun tearDown() {
        database.close()
    }

    // =========================================================================
    // 1. FLUJO CORRECTO: Inserción y consulta real en Base de Datos Room
    // =========================================================================
    @Test
    fun saveUserSession_and_getSavedUserSession_persistAndRetrieveCorrectlyInRoom() = runBlocking {
        // Arrange
        val user = User(
            id = 10,
            name = "Prueba Integracion Valkiric",
            email = "test.integration@valkiric.com",
            role = "client"
        )

        // Act - Persistir en Room a través del repositorio
        repository.saveUserSession(user)

        // Assert - Consultar directo de la BD real
        val retrievedUser = repository.getSavedUserSession()
        assertNotNull("El usuario guardado no debe ser nulo", retrievedUser)
        assertEquals(user.id, retrievedUser?.id)
        assertEquals(user.name, retrievedUser?.name)
        assertEquals(user.email, retrievedUser?.email)
        assertEquals(user.role, retrievedUser?.role)
    }

    // =========================================================================
    // 2. MANEJO DE ERROR / CASO LÍMITE: Consulta en BD vacía sin datos guardados
    // =========================================================================
    @Test
    fun getSavedUserSession_whenDatabaseIsEmpty_returnsNullWithoutCrash() = runBlocking {
        // Act - Limpiar tabla explícitamente
        repository.logout()

        // Assert - Consultar sesión cuando no existe ningún registro
        val retrievedUser = repository.getSavedUserSession()
        assertNull("Debe retornar null cuando no existe una sesión en la BD Room", retrievedUser)
    }
}
