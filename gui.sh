gui_title="Bash DBMS"
gui_status=""

function gui {
    zenity --title="$gui_title" --width=560 --height=460 "$@" 2> /dev/null
}

function gui_do {
    gui_status=$("$@" | sed 's/[<>&]//g')
}

function gui_page {
    typeset text=$1
    shift
    if [ -n "$gui_status" ]
    then
        text="$gui_status

$text"
    fi
    gui --list --text="$text" --column="Action" "$@" | sed 's/|.*//'
}

function gui_pick {
    typeset title=$1
    shift
    gui --list --text="Choose a $title" --column="$title" "$@" | sed 's/|.*//'
}

function gui_rows {
    typeset table=$1 col
    typeset -a columns
    for col in $(awk -F: '{print $1}' ".$table.meta")
    do
        columns[${#columns[@]}]="--column=$col"
    done
    gui --list --text="$2" --print-column=$(pk_number "$table") "${columns[@]}" $(sed 's/:/ /g' "$table") | sed 's/|.*//'
}

function gui_table_menu {
    typeset choice table pk col value out columns names i count
    typeset -a fields values
    cd "databases/$1"
    while true
    do
        gui_title="Bash DBMS - $1"
        choice=$(gui_page "Database: $1" "Create Table" "List Tables" "Drop Table" "Insert into Table" "Select From Table" "Delete From Table" "Update Table" "Back")
        gui_status=""
        case $choice in
        "Create Table")
            out=$(gui --forms --text="Create Table" --separator="|" --add-entry="Table name" --add-entry="Columns, like:  id int, name string" --add-entry="Primary key column")
            if [ $? -ne 0 ]
            then
                continue
            fi
            IFS='|' read -r table columns pk <<< "$out"
            IFS=' ,' read -r -a values <<< "$columns"
            gui_do create_table "$table" "$pk" "${values[@]}"
            continue
            ;;
        "List Tables")
            if [ -z "$(ls)" ]
            then
                gui_status="No tables yet"
            else
                gui --list --text="Tables in $1" --column="Table" $(ls) > /dev/null
            fi
            continue
            ;;
        "Back"|"")
            break
            ;;
        esac

        if [ -z "$(ls)" ]
        then
            gui_status="No tables yet"
            continue
        fi
        table=$(gui_pick "Table" $(ls))
        if [ -z "$table" ]
        then
            continue
        fi
        gui_title="Bash DBMS - $1 - $table"

        case $choice in
        "Drop Table")
            if gui --question --text="Drop table $table?"
            then
                gui_do drop_table "$table"
            fi
            ;;
        "Insert into Table")
            fields=()
            count=$(wc -l < ".$table.meta")
            i=1
            while [ $i -le $count ]
            do
                fields[${#fields[@]}]="--add-entry=$(col_info "$table" $i 1) ($(col_info "$table" $i 2))"
                let i=$i+1
            done
            out=$(gui --forms --text="Insert into $table" --separator="|" "${fields[@]}")
            if [ $? -eq 0 ]
            then
                IFS='|' read -r -a values <<< "$out|"
                gui_do insert_row "$table" "${values[@]}"
            fi
            ;;
        "Select From Table")
            gui_rows "$table" "Table $table: $(wc -l < "$table") rows" > /dev/null
            ;;
        "Delete From Table")
            pk=$(gui_rows "$table" "Click the row to delete, then OK")
            if [ -n "$pk" ]
            then
                if gui --question --text="Delete the row with primary key $pk?"
                then
                    gui_do delete_row "$table" "$pk"
                fi
            fi
            ;;
        "Update Table")
            pk=$(gui_rows "$table" "Click the row to update, then OK")
            if [ -n "$pk" ]
            then
                names=$(echo $(awk -F: '{print $1}' ".$table.meta") | sed 's/ /|/g')
                out=$(gui --forms --text="Update the row with primary key $pk" --separator="|" --add-combo="Column" --combo-values="$names" --add-entry="New value")
                if [ $? -eq 0 ]
                then
                    IFS='|' read -r col value <<< "$out"
                    gui_do update_row "$table" "$pk" "$col" "$value"
                fi
            fi
            ;;
        esac
    done
    cd ../..
    gui_title="Bash DBMS"
}

function gui_mode {
    typeset choice name
    which zenity > /dev/null 2>&1
    if [ $? -ne 0 ]
    then
        echo "zenity is not installed. Install it with: sudo apt install zenity"
        return 1
    fi
    gui_status=""
    while true
    do
        choice=$(gui_page "Main menu" "Create Database" "List Databases" "Connect To Database" "Drop Database" "Exit")
        gui_status=""
        case $choice in
        "Create Database")
            name=$(gui --entry --text="Database name:")
            if [ $? -eq 0 ]
            then
                gui_do create_db "$name"
            fi
            ;;
        "List Databases")
            if [ -z "$(ls databases)" ]
            then
                gui_status="No databases yet"
            else
                gui --list --text="Databases" --column="Database" $(ls databases) > /dev/null
            fi
            ;;
        "Connect To Database"|"Drop Database")
            if [ -z "$(ls databases)" ]
            then
                gui_status="No databases yet"
                continue
            fi
            name=$(gui_pick "Database" $(ls databases))
            if [ -z "$name" ]
            then
                continue
            fi
            if [ "$choice" = "Connect To Database" ]
            then
                gui_table_menu "$name"
            else
                if gui --question --text="Drop database $name and all its tables?"
                then
                    gui_do drop_db "$name"
                fi
            fi
            ;;
        *)
            break
            ;;
        esac
    done
}
