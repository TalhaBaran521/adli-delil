package tr.edu.gazi.adli.util;
import java.sql.SQLException;
public final class Messages {
    private Messages() {}
    public static String describe(Exception e) {
        if(e instanceof SQLException s) {
            String state=String.valueOf(s.getSQLState());
            if(state.startsWith("08")) return "Veritabanına ulaşılamadı. Bağlantı adresini ve sunucuyu kontrol edin.";
            return switch(state) {
                case "28P01","28000","42501" -> "Kullanıcı adı, parola veya erişim yetkisi geçersiz.";
                case "23503" -> "İlişkili kayıtlar bu işleme izin vermiyor.";
                case "23505" -> "Bu kod veya kayıt zaten kullanılıyor.";
                case "23514","23502" -> "Zorunlu alanları ve değerleri kontrol edin.";
                case "40P01","40001" -> "Eşzamanlı işlem gerçekleşti. Listeyi yenileyip tekrar deneyin.";
                default -> s.getMessage().split("\\R")[0];
            };
        }
        return e.getMessage();
    }
}
