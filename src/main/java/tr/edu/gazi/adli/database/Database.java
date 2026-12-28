package tr.edu.gazi.adli.database;

import java.io.*;
import java.nio.file.*;
import java.sql.*;
import java.util.Properties;

public final class Database {
    private Database() {}
    public static Connection connect(String user, String password) throws IOException, SQLException {
        Properties settings = new Properties();
        Path file = Path.of("application.properties");
        if (Files.exists(file)) try (Reader reader = Files.newBufferedReader(file)) { settings.load(reader); }
        String url = System.getenv().getOrDefault("ADLI_DB_URL", settings.getProperty("db.url", ""));
        if (!url.startsWith("jdbc:postgresql://")) throw new IOException("ADLI_DB_URL veya application.properties içinde db.url tanımlayın.");
        Properties login = new Properties();
        login.setProperty("user", user);
        login.setProperty("password", password);
        login.setProperty("connectTimeout", "6");
        return DriverManager.getConnection(url, login);
    }
}
