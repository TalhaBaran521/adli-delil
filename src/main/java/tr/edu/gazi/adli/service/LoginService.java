package tr.edu.gazi.adli.service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.SQLException;
import tr.edu.gazi.adli.database.Database;

public final class LoginService {
    private LoginService() {}

    public static EvidenceService login(String identity, String password)
            throws IOException, SQLException {
        if (identity.isBlank() || password.isEmpty()) throw new SQLException("Giriş alanlarını doldurun.");
        String input = identity.strip();
        String account;
        if ("admin".equalsIgnoreCase(input)) {
            account = "adli_u_yonetici";
        } else if (input.matches("adli_u_[a-z0-9_]{1,40}")) {
            account = input;
        } else {
            account = findAccount(input);
        }
        return new EvidenceService(Database.connect(account, password));
    }
    private static String findAccount(String identity) throws IOException, SQLException {
        String secret = System.getenv("ADLI_DIRECTORY_PASSWORD");
        Path file = Path.of(".local", "directory-password");
        if (secret == null && Files.isRegularFile(file)) secret = Files.readString(file).strip();
        if (secret == null || secret.isBlank()) throw new IOException("Personel girişi için scripts/giris-kur.ps1 kurulumunu tamamlayın.");
        try (var directory = Database.connect("adli_giris", secret);
             var query = directory.prepareStatement("SELECT * FROM adli.personel_hesabi(?)")) {
            query.setString(1, identity);
            try (var result = query.executeQuery()) {
                if (!result.next()) throw new SQLException("Ad soyad, sicil veya parola geçersiz.");
                String account = result.getString(1);
                if (result.next()) throw new DuplicateNameException();
                return account;
            }
        }
    }

    public static final class DuplicateNameException extends SQLException {
        public DuplicateNameException() { super("Bu adı birden fazla personel kullanıyor. Aynı alana sicil numaranızı yazın."); }
    }
}
