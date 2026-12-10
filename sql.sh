current_db=""

function check_where {
    typeset -u word=$2
    table_exists "$1"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    if [ "$word" != WHERE ]
    then
        echo "Syntax error: expected WHERE primary_key = value"
        return 1
    fi
    if [ "$3" != "$(col_info "$1" $(pk_number "$1") 1)" ]
    then
        echo "WHERE works only on the primary key column"
        return 1
    fi
    return 0
}

function run_sql {
    typeset line table pk col
    typeset -u k1 k2 k3 k4 kw
    typeset -l type
    line=$(echo "$1" | LC_ALL=C sed -e 's/\x1b\[32;2u/ /g' -e 's/\x1b\[27;2;32~/ /g' -e 's/\*/ all /g' -e 's/[^a-zA-Z0-9_.@ -]/ /g')
    set -- $line
    if [ $# -eq 0 ]
    then
        return 0
    fi
    k1=$1
    k2=$2
    k3=$3
    k4=$4
    case "$k1 $k2" in
    "CREATE DATABASE")
        create_db "$3"
        ;;
    "SHOW DATABASES")
        list_dbs
        ;;
    "DROP DATABASE")
        drop_db "$3"
        if [ "$3" = "$current_db" ]
        then
            current_db=""
        fi
        ;;
    "USE "*)
        db_exists "$2"
        if [ $? -eq 0 ]
        then
            current_db=$2
            echo "Database changed to $2"
        fi
        ;;
    *)
        if [ -z "$current_db" ]
        then
            echo "Unknown statement, or no database selected (type: USE name)"
            return 1
        fi
        cd "databases/$current_db"
        case "$k1 $k2" in
        "SHOW TABLES")
            list_tables
            ;;
        "DROP TABLE")
            drop_table "$3"
            ;;
        "CREATE TABLE")
            table=$3
            pk=""
            cols=()
            shift 3
            while [ $# -gt 0 ]
            do
                col=$1
                type=$2
                cols[${#cols[@]}]=$col
                cols[${#cols[@]}]=$type
                shift
                shift
                kw="$1 $2"
                if [ "$kw" = "PRIMARY KEY" ]
                then
                    pk=$col
                    shift 2
                fi
            done
            if [ -z "$pk" ]
            then
                echo "One column must be marked PRIMARY KEY"
            else
                create_table "$table" "$pk" "${cols[@]}"
            fi
            ;;
        "INSERT INTO")
            table=$3
            if [ "$k4" != VALUES ]
            then
                echo "Syntax error: expected INSERT INTO table VALUES (v1, v2, ...)"
            else
                cols=()
                shift 4
                while [ $# -gt 0 ]
                do
                    cols[${#cols[@]}]=$1
                    shift
                done
                insert_row "$table" "${cols[@]}"
            fi
            ;;
        "SELECT ALL")
            if [ "$k3" != FROM ]
            then
                echo "Syntax error: expected SELECT * FROM table"
            else
                if [ $# -eq 4 ]
                then
                    select_rows "$4"
                else
                    check_where "$4" "$5" "$6"
                    if [ $? -eq 0 ]
                    then
                        select_rows "$4" "$7"
                    fi
                fi
            fi
            ;;
        "DELETE FROM")
            check_where "$3" "$4" "$5"
            if [ $? -eq 0 ]
            then
                delete_row "$3" "$6"
            fi
            ;;
        "UPDATE "*)
            if [ "$k3" != SET ]
            then
                echo "Syntax error: expected UPDATE table SET column = value WHERE primary_key = value"
            else
                check_where "$2" "$6" "$7"
                if [ $? -eq 0 ]
                then
                    update_row "$2" "$8" "$4" "$5"
                fi
            fi
            ;;
        *)
            echo "Unknown statement"
            ;;
        esac
        cd ../..
        ;;
    esac
}

function sql_mode {
    typeset line
    typeset -u word
    echo "Type SQL statements. Type exit to go back to the menu."
    while true
    do
        echo "sql>"
        read line
        if [ $? -ne 0 ]
        then
            break
        fi
        word=$line
        case "$word" in
        EXIT|"EXIT;"|QUIT|"QUIT;")
            break
            ;;
        *)
            run_sql "$line"
            ;;
        esac
    done
}
