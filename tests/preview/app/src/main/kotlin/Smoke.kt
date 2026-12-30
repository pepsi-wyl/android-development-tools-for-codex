package dev.androidtools.smoke

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.sp

@Preview(widthDp = 288, heightDp = 96)
@Composable
fun GreetingPreview() {
    Box(Modifier.fillMaxSize().background(Color(0xFF132E2D)), contentAlignment = Alignment.Center) {
        BasicText("Compose Preview", style = TextStyle(color = Color.White, fontSize = 22.sp))
    }
}
