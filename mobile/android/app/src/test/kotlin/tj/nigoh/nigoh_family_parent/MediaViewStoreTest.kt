package tj.nigoh.nigoh_family_parent

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class MediaViewStoreTest {
    @Test
    fun keepsRealTitles() {
        assertEquals("How volcanoes work", MediaViewStore.cleanTitle("  How   volcanoes\nwork "))
    }

    @Test
    fun dropsDurationsAndNoise() {
        assertNull(MediaViewStore.cleanTitle("12:04"))
        assertNull(MediaViewStore.cleanTitle("ok"))
        assertNull(MediaViewStore.cleanTitle(null))
        assertNull(MediaViewStore.cleanTitle("x".repeat(300)))
    }
}
