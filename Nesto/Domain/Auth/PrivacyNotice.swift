//
//  PrivacyNotice.swift
//  Nesto
//

import Foundation

/// 6698 sayılı KVKK kapsamında aydınlatma metni.
///
/// Ders projesi için hazırlanmış bir taslaktır; gerçek bir hizmette hukuk danışmanının
/// onayından geçmelidir. Metin değişirse `version` artırılır ve kullanıcının hangi sürümü
/// onayladığı hesabında saklanır.
nonisolated enum PrivacyNotice {

    struct Section: Hashable, Identifiable {
        let title: String
        let body: String
        var id: String { title }
    }

    static let version = "2026-12-2"

    static let title = "Kişisel Verilerin Korunması Hakkında Aydınlatma Metni"

    static let summary = """
    Nesto olarak kişisel verilerini 6698 sayılı Kişisel Verilerin Korunması Kanunu'na (KVKK) \
    uygun şekilde işliyoruz. Bu metin hangi verileri, hangi amaçla ve ne kadar süre işlediğimizi anlatır.
    """

    static let sections: [Section] = [
        Section(
            title: "1. Veri sorumlusu",
            body: """
            Veri sorumlusu, Atatürk Üniversitesi Mobil Programlama dersi kapsamında Nesto uygulamasını \
            geliştiren proje ekibidir. Uygulama bir ders projesidir ve ticari amaçla kullanılmaz.
            """
        ),
        Section(
            title: "2. İşlenen kişisel veriler",
            body: """
            • Kimlik ve iletişim: ad, soyad, e-posta adresi.
            • Hesap güvenliği: şifrenin geri döndürülemez özeti (şifrenin kendisi saklanmaz), \
            Apple ile girişte Apple'ın verdiği kullanıcı kimliği.
            • Kullanım: rezervasyonlar (mekân, masa, tarih, saat), giriş (check-in) zamanı, masa tercihleri.
            • İzin bilgileri: bu metni onayladığın tarih ve metnin sürümü.
            """
        ),
        Section(
            title: "3. İşleme amaçları",
            body: """
            Hesabını oluşturmak ve oturum açmanı sağlamak, masa rezervasyonu yapmak ve yönetmek, \
            mekâna QR kod ile girişini doğrulamak, hatırlatma bildirimleri göndermek ve sana uygun \
            masaları önermek.
            """
        ),
        Section(
            title: "4. Hukuki sebep",
            body: """
            Verilerin, KVKK m.5/2-c uyarınca hizmet sözleşmesinin kurulması ve ifası, m.5/2-ç uyarınca \
            hukuki yükümlülüklerin yerine getirilmesi ve m.5/2-f uyarınca hizmetin güvenliğinin \
            sağlanması için meşru menfaat hukuki sebeplerine dayanarak işlenir. Bildirimler, \
            cihazının bildirim izni ile ayrıca senin onayına bağlıdır.
            """
        ),
        Section(
            title: "5. Saklama yeri ve aktarım",
            body: """
            Hesap, rezervasyon ve tercih bilgilerin Supabase'in Almanya'daki (Frankfurt) veritabanında \
            saklanır; bu, verilerinin yurt dışında tutulması demektir. Şifrenin yalnızca özeti sunucudadır; \
            oturum anahtarın telefonunun Anahtar Zinciri'nde tutulur. Hava durumunu göstermek için yalnızca mekânın konumu Open-Meteo'ya gönderilir; \
            senin konumun ya da kimlik bilgilerin gönderilmez. Diğer kullanıcılar ve işletme \
            sahipleri masanın dolu olduğunu görür, kimin ayırdığını görmez. Yönetici, firma sahibi yapılan \
            hesabın e-postasını görür.
            """
        ),
        Section(
            title: "6. Saklama süresi",
            body: """
            Verilerin hesabın açık olduğu sürece saklanır. Profil ekranından hesabını sildiğinde \
            hesabın, rezervasyonların, tercihlerin ve şifre özetin veritabanından kalıcı olarak silinir.
            """
        ),
        Section(
            title: "7. Hakların (KVKK m.11)",
            body: """
            Verilerinin işlenip işlenmediğini öğrenme, işlenmişse bilgi talep etme, amacına uygun \
            kullanılıp kullanılmadığını öğrenme, aktarıldığı üçüncü kişileri bilme, eksik ya da yanlış \
            işlenmişse düzeltilmesini, silinmesini ya da yok edilmesini isteme, otomatik sistemlerle \
            analiz sonucu aleyhine bir sonuç çıkmasına itiraz etme ve zarara uğraman hâlinde \
            giderilmesini talep etme haklarına sahipsin. Adını profilden düzeltebilir, hesabını \
            profilden silebilirsin.
            """
        )
    ]
}
