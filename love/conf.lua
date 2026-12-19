function love.conf(t)
  t.identity = "survivors_arena_love"
  t.version = "11.4"
  t.window.title = "Yefferson José"
  t.window.icon = "icon.png"          -- emblema del diamante esmeralda como icono de la app
  t.window.width = 960
  t.window.height = 640
  t.window.resizable = true
  t.window.minwidth = 480
  t.window.minheight = 320
  t.window.highdpi = true        -- usa la resolución nativa del dispositivo (nítido en móvil)
  t.window.fullscreen = false    -- en móvil se activa pantalla completa inmersiva en love.load (setFullscreen)
  t.modules.touch = true
  t.modules.joystick = true
  -- NOTA (APK): la orientación horizontal se fija en el AndroidManifest.xml
  -- (android:screenOrientation="landscape") al empaquetar, no desde aquí.
end
