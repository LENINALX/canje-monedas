# 🌱 EcoCoins - Sistema de Gestión de Reciclaje

Aplicación Flutter para gestionar y gamificar el reciclaje de botellas en entornos educativos. Los estudiantes ganan monedas digitales por reciclar botellas y pueden canjearlas por premios.

**Tecnologías:** Flutter • Firebase (Auth + Firestore) • Material Design 3

---

## 📋 Requisitos Previos

Antes de comenzar, asegúrate de tener instalado en tu PC:

### 1. **Flutter SDK** (versión 3.10+)
   - Descarga desde: https://flutter.dev/docs/get-started/install
   - Verifica la instalación:
     ```bash
     flutter --version
     dart --version
     ```

### 2. **Git**
   - Descarga desde: https://git-scm.com/
   - Verifica:
     ```bash
     git --version
     ```

### 3. **Android Studio o Xcode**
   - **Android:** Android Studio 2022.1+ ([descargar](https://developer.android.com/studio))
   - **iOS:** Xcode 13+ (en macOS)

### 4. **Emulador o Dispositivo Físico**
   - Emulador Android: Crea uno desde Android Studio
   - O conecta un dispositivo físico con USB Debug habilitado

---

## 🚀 Instalación y Configuración

### **Paso 1: Clonar el Repositorio**
```bash
git clone <URL_DEL_REPOSITORIO>
cd CoinsAPP
```

### **Paso 2: Verificar Dispositivos Conectados**
```bash
flutter devices
```
Debes ver tu emulador o dispositivo físico en la lista.

### **Paso 3: Obtener Dependencias**
```bash
flutter pub get
```

### **Paso 4: Configurar Firebase** ⚠️ Importante

Esta app usa Firebase para autenticación y base de datos. Necesitas:

1. Crear un proyecto en [Firebase Console](https://console.firebase.google.com/)
2. Registrar tu app Android:
   - Descargar `google-services.json`
   - Colocar en: `android/app/`
3. (Opcional) Para iOS, descargar `GoogleService-Info.plist`

**Si solo usas para desarrollo local:**
- Las credenciales ya están configuradas en `lib/firebase_options.dart`
- Asegúrate que tu proyecto Firebase permita acceso anónimo temporal

### **Paso 5: Generar Archivos Necesarios** (si aplica)
```bash
flutter pub run build_runner build
```

---

## ▶️ Ejecutar la Aplicación

### **En Emulador o Dispositivo**
```bash
flutter run
```

Comandos útiles durante ejecución:
- `r` - Hot Reload (recarga rápida)
- `R` - Hot Restart (reinicio con estado limpio)
- `q` - Salir

### **Con Modo Debug Específico**
```bash
# En dispositivo específico
flutter run -d <device_id>

# En modo release (más rápido)
flutter run --release
```

### **Build para Android (APK)**
```bash
flutter build apk --release
```
El APK estará en: `build/app/outputs/flutter-apk/app-release.apk`

### **Build para Android (App Bundle - Play Store)**
```bash
flutter build appbundle --release
```

---

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                      # Punto de entrada
├── firebase_options.dart          # Config Firebase
├── core/
│   ├── constants/                # Colores, constantes
│   └── theme/                    # Tema de la app
├── features/
│   ├── auth/                     # Login
│   ├── student/                  # Pantallas estudiante
│   ├── teacher/                  # Pantallas profesor
│   ├── admin/                    # Pantallas admin
│   └── rewards/                  # Canjes
├── models/                        # Modelos de datos
├── services/                      # Firebase, Auth
└── widgets/                       # Componentes reutilizables
```

---

## 🔧 Solución de Problemas

### **"flutter: command not found"**
- Flutter no está en PATH. Agrega la ruta del SDK a las variables de entorno.
- Reinicia la terminal después.

### **"No connected devices"**
```bash
# Habilitar ADB en tu dispositivo
# O crear un emulador
flutter emulators --launch <emulator_name>
```

### **Error: "Gradle build failed"**
```bash
flutter clean
flutter pub get
flutter run
```

### **Error de Firebase**
- Verifica que `google-services.json` esté en `android/app/`
- Comprueba que el proyecto Firebase sea accesible
- Revisa reglas de Firestore en Firebase Console

### **Lentitud en Hot Reload**
```bash
flutter run --no-pub
```

---

## 👤 Roles y Acceso

| Rol | Email | Contraseña | Acceso |
|-----|-------|-----------|--------|
| Admin | `admin@ecocoins.edu` | `12345678` | Gestión de usuarios, premios, estadísticas |
| Profesor | `profesor@eco.com` | `1234567` | Registrar entregas de botellas |
| Estudiante | `estudiante@eco.com` | `123456` | Ver saldo, canjear premios, historial |

*Nota: Estas son credenciales de prueba. Cambialas en producción.*

---

## 📦 Dependencias Principales

- **firebase_core** - Inicialización Firebase
- **firebase_auth** - Autenticación
- **cloud_firestore** - Base de datos
- **flutter_riverpod** - State management
- **google_fonts** - Tipografía
- **uuid** - Generación de IDs

---

## 🔐 Variables de Entorno (opcional)

Si necesitas separar configuraciones por ambiente:
```bash
# .env (agregar a .gitignore)
FIREBASE_PROJECT_ID=tu_proyecto
FIREBASE_API_KEY=tu_clave
```

---

## 📝 Comandos Útiles

```bash
# Analizar código
flutter analyze

# Ejecutar tests
flutter test

# Formato de código
dart format .

# Actualizar dependencias
flutter pub upgrade

# Limpiar caché
flutter clean
```

---

## 🆘 Contacto y Soporte

Para problemas o preguntas:
- Revisa la [documentación oficial de Flutter](https://flutter.dev/docs)
- Consulta [Firebase Docs](https://firebase.google.com/docs)

---

## 📄 Licencia

Este proyecto es de uso educativo.

**¡Listo! Ahora puedes ejecutar la app en cualquier PC. 🚀**
