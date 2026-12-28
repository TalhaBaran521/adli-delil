package tr.edu.gazi.adli.controller;
import java.util.*;
import java.util.function.Supplier;
import javafx.geometry.Insets;
import javafx.scene.control.*;
import javafx.scene.layout.GridPane;
import javafx.stage.Window;
import tr.edu.gazi.adli.model.Rows;

final class Form {
    private final Dialog<ButtonType> dialog = new Dialog<>();
    private final GridPane grid = new GridPane();
    private int row;
    Form(Window owner,String title) {
        dialog.initOwner(owner); dialog.setTitle(title); dialog.setHeaderText(title);
        grid.setPadding(new Insets(16)); grid.setHgap(12); grid.setVgap(12);
        dialog.getDialogPane().setContent(grid);
        dialog.getDialogPane().getButtonTypes().addAll(new ButtonType("Kaydet",ButtonBar.ButtonData.OK_DONE),new ButtonType("Vazgeç",ButtonBar.ButtonData.CANCEL_CLOSE));
    }
    private void field(String name,Control control) {
        grid.addRow(row++,new Label(name),control); control.setPrefWidth(310);
    }
    Supplier<String> text(String name,String initial) {
        var input=new TextField(initial); field(name,input); return ()->required(input.getText(),name);
    }
    Supplier<String> password() {
        var input=new PasswordField(); field("İlk parola (en az 12 karakter)",input); return input::getText;
    }
    Supplier<Boolean> check(String name,boolean initial) {
        var input=new CheckBox(); input.setSelected(initial); field(name,input); return input::isSelected;
    }
    Supplier<String> role(String initial) {
        var input=new ComboBox<String>(); input.getItems().addAll("Adli Personel","Yönetici"); input.setValue(initial); field("Rol",input); return input::getValue;
    }
    record Choice(int id,String label) { @Override public String toString(){return label;} }
    static List<Choice> choices(Rows rows,String label) {
        int index=rows.columns().indexOf(label);
        return rows.values().stream().map(r->new Choice(Integer.parseInt(r.getFirst()),r.getFirst()+" · "+r.get(index))).toList();
    }
    Supplier<Integer> pick(String name,Rows rows,String label) {
        var input=new ComboBox<Choice>(); input.getItems().addAll(choices(rows,label)); field(name,input);
        return ()->{if(input.getValue()==null) throw new IllegalArgumentException(name+" seçin."); return input.getValue().id();};
    }
    private static String required(String value,String name) {
        if(value==null || value.isBlank()) throw new IllegalArgumentException(name+" boş bırakılamaz.");
        return value.strip();
    }
    void submit(RunnableChecked action) {
        var save=dialog.getDialogPane().lookupButton(dialog.getDialogPane().getButtonTypes().getFirst());
        save.addEventFilter(javafx.event.ActionEvent.ACTION,event->{
            try {action.run();} catch(Exception e){event.consume(); Workspace.error(dialog.getDialogPane().getScene().getWindow(),e);}
        });
        dialog.showAndWait();
    }
    interface RunnableChecked { void run() throws Exception; }
}
