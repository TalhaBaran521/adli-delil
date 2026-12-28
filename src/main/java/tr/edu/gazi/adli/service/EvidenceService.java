package tr.edu.gazi.adli.service;
import java.sql.*;
import tr.edu.gazi.adli.model.*;
import tr.edu.gazi.adli.repository.JdbcRepository;

public final class EvidenceService implements AutoCloseable {
    private final Connection db;
    private final JdbcRepository repo;
    public final Session session;
    public EvidenceService(Connection db) throws SQLException {
        this.db=db;
        repo=new JdbcRepository(db);
        try {
            var rows=repo.read("SELECT personel,ad,rol FROM adli.oturum").values();
            if(rows.isEmpty()) throw new SQLException("Aktif bir personel hesabı gerekiyor.");
            var r=rows.getFirst();
            session=new Session(Integer.parseInt(r.get(0)),r.get(1),r.get(2));
            repo.execute("SET TIME ZONE 'Europe/Istanbul'");
        } catch(SQLException e) { db.close(); throw e; }
    }
    public Rows list(Page page) throws SQLException {
        return repo.read("SELECT * FROM adli."+page.view+" ORDER BY "+(page==Page.ZINCIR?"zaman,id":"1"));
    }
    public Rows report(Report r,Object... args) throws SQLException {
        if(!session.yonetici()) throw new SQLException("Raporlar için yönetici yetkisi gerekiyor.");
        return repo.read(r.sql,args);
    }
    public void catalog(Page page,String action,Integer id,String name,String code,String address) throws SQLException {
        String table=switch(page){case OLAY->"olay_yerleri"; case DTUR->"delil_turleri"; case ITUR->"inceleme_turleri"; default->throw new IllegalArgumentException();};
        repo.execute("SELECT adli.tanim(?,?,?,?,?,?)",table,action,id,name,code,address);
    }
    public void person(Integer id,String sicil,String ad,boolean aktif,boolean yetki) throws SQLException {
        repo.execute("SELECT adli.personel_yaz(?,?,?,?,?)",id,sicil,ad,aktif,yetki);
    }
    public void account(int p,String h,String role,boolean active,String password) throws SQLException {
        repo.execute("SELECT adli.hesap_yaz(?,?,?,?,?)",p,h,role,active,password);
    }
    public Rows staffWithoutAccount() throws SQLException {
        return repo.read("SELECT p.id,p.ad FROM adli.v_personel p WHERE adli.yonetici() AND NOT EXISTS " +
                "(SELECT FROM adli.v_hesap k WHERE k.personel=p.id) ORDER BY p.ad,p.id");
    }
    public void createUser(String badge,String name,String login,String password,String role,boolean transfer) throws SQLException {
        if (!login.matches("adli_u_[a-z0-9_]{1,40}"))
            throw new IllegalArgumentException("adli_u_ sonrasına 1–40 küçük Latin harfi, rakam veya alt çizgi girin.");
        boolean ownsTransaction=db.getAutoCommit();
        if(ownsTransaction) db.setAutoCommit(false);
        Savepoint start=ownsTransaction ? null : db.setSavepoint();
        try {
            person(null,badge,name,true,transfer);
            var rows=repo.read("SELECT id FROM adli.v_personel WHERE sicil=?",badge).values();
            int personId=Integer.parseInt(rows.getFirst().getFirst());
            account(personId,login,role,true,password);
            if(ownsTransaction) db.commit();
            else db.releaseSavepoint(start);
        } catch(SQLException | RuntimeException error) {
            if(ownsTransaction) db.rollback();
            else db.rollback(start);
            throw error;
        } finally {
            if(ownsTransaction) db.setAutoCommit(true);
        }
    }
    public void assign(int place,int person,boolean add) throws SQLException { repo.execute("SELECT adli.gorev(?,?,?)",place,person,add); }
    public void evidence(Integer id,String code,Integer place,Integer type,String description) throws SQLException {
        repo.execute("SELECT adli.delil_yaz(?,?,?,?,?)",id,code,place,type,description);
    }
    public void review(Integer id,Integer evidence,Integer type,String result) throws SQLException {
        repo.execute("SELECT adli.inceleme_yaz(?,?,?,?)",id,evidence,type,result);
    }
    public void transfer(int evidence,int recipient,String reason) throws SQLException { repo.execute("CALL adli.aktar(?,?,?)",evidence,recipient,reason); }
    public void close() throws SQLException { db.close(); }
}
