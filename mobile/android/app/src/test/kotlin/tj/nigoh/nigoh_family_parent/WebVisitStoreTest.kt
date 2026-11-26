package tj.nigoh.nigoh_family_parent

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WebVisitStoreTest {
    @Test
    fun keepsOnlyTheDomain() {
        assertEquals("youtube.com", WebVisitStore.domainOf("https://www.youtube.com/watch?v=1"))
        assertEquals("youtube.com", WebVisitStore.domainOf("m.youtube.com/shorts"))
        assertEquals("wikipedia.org", WebVisitStore.domainOf("Wikipedia.org"))
        assertEquals("example.tj", WebVisitStore.domainOf("example.tj:8080/a#b"))
    }

    @Test
    fun ignoresTypedSearchesAndJunk() {
        assertNull(WebVisitStore.domainOf("how to draw a cat"))
        assertNull(WebVisitStore.domainOf("localhost"))
        assertNull(WebVisitStore.domainOf(""))
        assertNull(WebVisitStore.domainOf(null))
    }
}
