package com.stockcheck.backend.inventory;

import com.stockcheck.backend.TestcontainersConfiguration;
import org.springframework.context.annotation.Import;
import com.stockcheck.backend.product.Product;
import com.stockcheck.backend.product.ProductRepository;
import com.stockcheck.backend.shop.Shop;
import com.stockcheck.backend.shop.ShopRepository;
import com.stockcheck.backend.tenant.Tenant;
import com.stockcheck.backend.tenant.TenantRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;

import java.math.BigDecimal;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@Import(TestcontainersConfiguration.class)
class StockMovementRepositoryTest {

    @Autowired
    private TenantRepository tenantRepository;

    @Autowired
    private ShopRepository shopRepository;

    @Autowired
    private ProductRepository productRepository;

    @Autowired
    private StockMovementRepository stockMovementRepository;

    private Tenant tenantA;
    private Tenant tenantB;
    private Product productA;
    private Product productB;

    @BeforeEach
    void setUp() {
        tenantA = tenantRepository.saveAndFlush(new Tenant("Tenant A"));
        tenantB = tenantRepository.saveAndFlush(new Tenant("Tenant B"));
        productA = saveProduct(tenantA, "Product A");
        productB = saveProduct(tenantB, "Product B");

        stockMovementRepository.saveAndFlush(new StockMovement(productA, StockMovementType.SALE, -1, null));
        stockMovementRepository.saveAndFlush(new StockMovement(productB, StockMovementType.SALE, -2, null));
        stockMovementRepository.saveAndFlush(new StockMovement(productB, StockMovementType.RETURN, 2, null));
    }

    @Test
    @DisplayName("product filter returns movements only when the product belongs to the given tenant")
    void productFilterIsScopedToTenant() {
        List<StockMovement> own = stockMovementRepository.findByProductIdAndTenantId(productB.getId(), tenantB.getId());
        List<StockMovement> foreign = stockMovementRepository.findByProductIdAndTenantId(productB.getId(), tenantA.getId());

        assertThat(own).hasSize(2).allSatisfy(m -> assertThat(m.getProduct().getId()).isEqualTo(productB.getId()));
        assertThat(foreign).isEmpty();
    }

    @Test
    @DisplayName("tenant-wide list contains only the tenant's own movements")
    void tenantListIsScopedToTenant() {
        List<StockMovement> movements = stockMovementRepository.findByTenantId(tenantA.getId());

        assertThat(movements).hasSize(1);
        assertThat(movements.getFirst().getProduct().getId()).isEqualTo(productA.getId());
    }

    private Product saveProduct(Tenant tenant, String name) {
        Shop shop = shopRepository.saveAndFlush(new Shop(tenant, "Main", null));
        return productRepository.saveAndFlush(new Product(
                shop, null, name, null, null, null,
                new BigDecimal("10.00"), new BigDecimal("15.00"), 5
        ));
    }
}
