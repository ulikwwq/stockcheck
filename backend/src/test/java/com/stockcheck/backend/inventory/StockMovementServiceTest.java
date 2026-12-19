package com.stockcheck.backend.inventory;

import com.stockcheck.backend.security.StockcheckPrincipal;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;

import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class StockMovementServiceTest {

    @Mock
    private StockMovementRepository stockMovementRepository;

    @InjectMocks
    private StockMovementService stockMovementService;

    private UUID tenantA;

    @BeforeEach
    void setUp() {
        tenantA = UUID.randomUUID();
        StockcheckPrincipal admin = new StockcheckPrincipal(
                UUID.randomUUID(), tenantA, "admin_a", "Admin", "A", "pass", true, List.of("ADMINISTRATOR")
        );
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(admin, null, admin.getAuthorities())
        );
    }

    @AfterEach
    void tearDown() {
        SecurityContextHolder.clearContext();
    }

    @Test
    @DisplayName("product filter queries with the caller's tenant, so another tenant's product yields an empty list")
    void productFilterUsesCallerTenant() {
        UUID productOfTenantB = UUID.randomUUID();
        when(stockMovementRepository.findByProductIdAndTenantId(productOfTenantB, tenantA)).thenReturn(List.of());

        List<StockMovementResponse> result = stockMovementService.getStockMovements(productOfTenantB);

        assertThat(result).isEmpty();
        verify(stockMovementRepository).findByProductIdAndTenantId(productOfTenantB, tenantA);
        verify(stockMovementRepository, never()).findByTenantId(any());
    }

    @Test
    @DisplayName("without a product filter the list is scoped to the caller's tenant")
    void listUsesCallerTenant() {
        when(stockMovementRepository.findByTenantId(tenantA)).thenReturn(List.of());

        assertThat(stockMovementService.getStockMovements(null)).isEmpty();
        verify(stockMovementRepository).findByTenantId(tenantA);
    }
}
