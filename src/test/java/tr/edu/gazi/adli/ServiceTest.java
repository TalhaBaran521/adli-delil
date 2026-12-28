package tr.edu.gazi.adli;

import java.sql.*;
import java.time.LocalDate;
import java.util.concurrent.*;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import tr.edu.gazi.adli.database.Database;
import tr.edu.gazi.adli.model.*;
import tr.edu.gazi.adli.service.EvidenceService;
import tr.edu.gazi.adli.service.LoginService;
import tr.edu.gazi.adli.util.Messages;
import static org.junit.jupiter.api.Assertions.*;

class ServiceTest {
    @Test void constraintErrorIsLocalized(){
        assertEquals("İlişkili kayıtlar bu işleme izin vermiyor.",Messages.describe(new SQLException("foreign key","23503")));
    }
    @Test void rolesAreSeparated(){assertFalse(new Session(2,"Ayşe","Adli Personel").yonetici());}
    @Test @EnabledIfEnvironmentVariable(named="ADLI_TEST_PASSWORD",matches=".+")
    void fullNameAndPortalChecks() throws Exception {
        String password=System.getenv("ADLI_TEST_PASSWORD");
        for(String name:java.util.List.of("Emre Akın","emre akın"," EMRE  AKIN ","G003")){
            try(var emre=LoginService.login(name,password)){
                assertEquals(3,emre.session.personel());
            }
        }
        assertThrows(SQLException.class,()->LoginService.login("Emre Akın","wrong-password"));
        try(var worker=LoginService.login("adli_u_emre",password)){assertFalse(worker.session.yonetici());}
        assertThrows(SQLException.class,()->LoginService.login("Deniz Aydın",password));
        try(var dir=Database.connect("adli_giris",System.getenv("ADLI_DIRECTORY_PASSWORD"));
            var q=dir.createStatement()){
            assertThrows(SQLException.class,()->q.executeQuery("SELECT * FROM adli.deliller"));
        }
    }
    private Connection connect(String user) throws Exception {
        return Database.connect("adli_u_"+user,System.getenv("ADLI_TEST_PASSWORD"));
    }
    @Test @EnabledIfEnvironmentVariable(named="ADLI_TEST_PASSWORD",matches=".+")
    void adminCreatesUserAtomically() throws Exception {
        String password=System.getenv("ADLI_TEST_PASSWORD");
        try(var manager=new EvidenceService(connect("yonetici"));var worker=new EvidenceService(connect("ayse"))){
            assertThrows(SQLException.class,()->worker.createUser("T-NEW","Elif Şen","adli_u_elif",password,"Adli Personel",false));
            assertThrows(SQLException.class,()->manager.createUser("T-NEW","Elif Şen","adli_u_emre",password,"Adli Personel",false));
            manager.createUser("T-NEW","Elif Şen","adli_u_elif",password,"Adli Personel",false);
            try(var created=LoginService.login("elif şen",password)){
                assertEquals("Elif Şen",created.session.ad());
                assertFalse(created.session.yonetici());
            }
        }
    }
    @Test @EnabledIfEnvironmentVariable(named="ADLI_TEST_PASSWORD",matches=".+")
    void duplicateNamesRequireBadgeAndRenamesTakeEffect() throws Exception {
        String password=System.getenv("ADLI_TEST_PASSWORD");
        try(var manager=new EvidenceService(connect("yonetici"))){
            manager.person(null,"T-LOGIN","EMRE AKIN",true,false);
            int id=manager.list(Page.PERSONEL).values().stream()
                .filter(row->row.get(1).equals("T-LOGIN"))
                .mapToInt(row->Integer.parseInt(row.getFirst())).findFirst().orElseThrow();
            manager.account(id,"adli_u_login_test","Adli Personel",true,password);
            try {
                assertThrows(LoginService.DuplicateNameException.class,()->LoginService.login("emre akın",password));
                try(var named=LoginService.login("T-LOGIN",password)){
                    assertEquals(id,named.session.personel());
                }
                manager.person(id,"T-LOGIN","İpek Çelik",true,false);
                try(var renamed=LoginService.login("İPEK ÇELİK",password)){
                    assertEquals(id,renamed.session.personel());
                }
                manager.account(id,null,"Adli Personel",false,null);
                assertThrows(SQLException.class,()->LoginService.login("ipek çelik",password));
            } finally {manager.person(id,"T-LOGIN","İpek Çelik",false,false);}
        }
    }
    @Test @EnabledIfEnvironmentVariable(named="ADLI_TEST_PASSWORD",matches=".+")
    void loginReportsAndScope() throws Exception {
        try(var manager=new EvidenceService(connect("yonetici"));var worker=new EvidenceService(connect("ayse"))){
            assertTrue(manager.session.yonetici());
            for(Report r:Report.values()){
                Object[] args=switch(r){case OLAY,GECMIS->new Object[]{1};case ZIMMET->new Object[]{3};
                case TARIH->new Object[]{LocalDate.now().minusDays(2),LocalDate.now().plusDays(2)};default->new Object[0];};
                assertFalse(manager.report(r,args).values().isEmpty(),r.title);
            }
            assertTrue(worker.list(Page.OLAY).values().stream().noneMatch(row->row.getFirst().equals("2")));
            assertThrows(SQLException.class,()->worker.person(null,"X","X",true,true));
        }
    }
    @Test @EnabledIfEnvironmentVariable(named="ADLI_TEST_PASSWORD",matches=".+")
    void concurrentHandoverCommitsOnlyOnce() throws Exception {
        try(var db=connect("emre");var other=connect("emre");var first=new EvidenceService(db);
            var second=new EvidenceService(other);var executor=Executors.newSingleThreadExecutor()){
            String code="T-"+java.util.UUID.randomUUID();
            first.evidence(null,code,1,1,"Eşzamanlılık testi");
            int id=first.list(Page.DELIL).values().stream().filter(row->row.get(1).equals(code)).mapToInt(row->Integer.parseInt(row.getFirst())).findFirst().orElseThrow();
            db.setAutoCommit(false);
            try {
                first.transfer(id,2,"İlk teslim");
                var ready=new CountDownLatch(1);
                var attempt=executor.submit(()->{ready.countDown();return assertThrows(SQLException.class,()->second.transfer(id,2,"İkinci teslim"));});
                assertTrue(ready.await(3,TimeUnit.SECONDS));
                assertThrows(TimeoutException.class,()->attempt.get(250,TimeUnit.MILLISECONDS));
                db.commit();
                assertEquals("P0001",attempt.get(5,TimeUnit.SECONDS).getSQLState());
                assertEquals(2,first.list(Page.ZINCIR).values().stream().filter(row->row.get(1).equals(""+id)).count());
            } finally {db.rollback();}
        }
    }
}
