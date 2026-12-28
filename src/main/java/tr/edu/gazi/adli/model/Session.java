package tr.edu.gazi.adli.model;
public record Session(int personel, String ad, String rol) {
    public boolean yonetici() { return "Yönetici".equals(rol); }
}
