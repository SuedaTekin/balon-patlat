/// Supabase proje bilgileri (Project Settings → API).
/// anon/publishable anahtar uygulamaya gömülmek içindir; güvenliği
/// veritabanındaki RLS kuralları sağlar. service_role anahtarını ASLA buraya koyma.
const supabaseUrl = 'https://fsgeolgcxljcgirlquie.supabase.co';
const supabaseAnonKey = 'sb_publishable_83zL9Mun4i38zUp7Z7oppQ_wdzNLiTP';

/// Gizlilik politikası (GitHub Pages).
const privacyUrl = 'https://suedatekin.github.io/balon-patlat-gizlilik/';

/// Google ile giriş: Google Cloud Console'daki **Web uygulaması** OAuth
/// istemci kimliği (….apps.googleusercontent.com). Boşken Google düğmesi
/// "henüz ayarlanmadı" der. Gizli anahtar (client secret) buraya KONMAZ.
const googleWebClientId =
    '112515500219-ueaggouadljhtf49u444mvc9uuj16cin.apps.googleusercontent.com';
