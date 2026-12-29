package tr.edu.gazi.adli.repository;

import java.sql.*;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.*;
import tr.edu.gazi.adli.model.Rows;

public final class JdbcRepository {
    private static final DateTimeFormatter DISPLAY_TIME = DateTimeFormatter
            .ofPattern("uuuu-MM-dd HH:mm:ss.SSSSSS", Locale.ROOT)
            .withZone(ZoneId.of("Europe/Istanbul"));
    private final Connection db;
    public JdbcRepository(Connection db) { this.db = db; }

    private PreparedStatement prepare(String sql, Object[] args) throws SQLException {
        PreparedStatement ps = db.prepareStatement(sql);
        try {
            for (int i = 0; i < args.length; i++) ps.setObject(i + 1, args[i]);
            return ps;
        } catch (SQLException ex) { ps.close(); throw ex; }
    }
    public Rows read(String sql, Object... args) throws SQLException {
        try (var ps = prepare(sql, args); var rs = ps.executeQuery()) {
            var labels = new ArrayList<String>();
            var metadata = rs.getMetaData();
            boolean[] timestampColumns = new boolean[metadata.getColumnCount()];
            for (int i = 1; i <= timestampColumns.length; i++) {
                labels.add(metadata.getColumnLabel(i));
                timestampColumns[i - 1] = "timestamptz".equals(metadata.getColumnTypeName(i));
            }
            var values = new ArrayList<List<String>>();
            while (rs.next()) {
                var row = new ArrayList<String>();
                for (int i = 1; i <= labels.size(); i++) {
                    if (timestampColumns[i - 1]) {
                        var timestamp = rs.getObject(i, OffsetDateTime.class);
                        row.add(timestamp == null ? "" : DISPLAY_TIME.format(timestamp));
                    } else {
                        row.add(Objects.toString(rs.getObject(i), ""));
                    }
                }
                values.add(row);
            }
            return new Rows(labels, values);
        }
    }
    public void execute(String sql, Object... args) throws SQLException {
        try (var ps = prepare(sql, args)) { ps.execute(); }
    }
}
