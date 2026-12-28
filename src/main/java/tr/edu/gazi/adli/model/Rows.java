package tr.edu.gazi.adli.model;
import java.util.List;
public record Rows(List<String> columns, List<List<String>> values) {}
