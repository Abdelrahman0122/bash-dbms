function table_exists {
    valid_name "$1"
    if [ $? -eq 0 -a -f "$1" -a -f ".$1.meta" ]
    then
        return 0
    fi
    echo "Table $1 does not exist"
    return 1
}

function col_info {
    awk -F: '{if (NR=='$2') print $'$3'}' ".$1.meta"
}

function pk_number {
    awk -F: '{if ($3=="pk") print NR}' ".$1.meta"
}

function find_row {
    typeset pkn=$(pk_number "$1")
    valid_value string "$2"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    awk -F: '{if ($'$pkn'=="'$2'") print NR}' "$1"
}

function create_table {
    typeset table=$1 pk=$2 found=0 flag
    valid_name "$table"
    if [ $? -ne 0 ]
    then
        echo "Invalid table name: start with a letter or _ and use only letters, digits and _"
        return 1
    fi
    if [ -f "$table" ]
    then
        echo "Table $table already exists"
        return 1
    fi
    shift 2
    if [ $# -eq 0 ]
    then
        echo "A table needs at least one column"
        return 1
    fi
    > ".$table.meta"
    while [ $# -gt 0 ]
    do
        valid_name "$1"
        if [ $? -ne 0 ]
        then
            echo "Invalid column name: $1"
            rm ".$table.meta"
            return 1
        fi
        if [ "$2" != int -a "$2" != string ]
        then
            echo "Invalid type for $1: use int or string"
            rm ".$table.meta"
            return 1
        fi
        if grep "^$1:" ".$table.meta" > /dev/null
        then
            echo "Column $1 is repeated"
            rm ".$table.meta"
            return 1
        fi
        flag=""
        if [ "$1" = "$pk" ]
        then
            flag=pk
            found=1
        fi
        echo "$1:$2:$flag" >> ".$table.meta"
        shift 2
    done
    if [ $found -eq 0 ]
    then
        echo "Primary key $pk is not one of the columns"
        rm ".$table.meta"
        return 1
    fi
    > "$table"
    echo "Table $table created"
}

function list_tables {
    if [ -z "$(ls)" ]
    then
        echo "No tables yet"
    else
        ls
    fi
}

function drop_table {
    table_exists "$1"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    rm "$1" ".$1.meta"
    echo "Table $1 dropped"
}

function insert_row {
    typeset table=$1 row="" i=1 pkn name type
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    shift
    if [ $# -ne $(wc -l < ".$table.meta") ]
    then
        echo "Wrong number of values"
        return 1
    fi
    pkn=$(pk_number "$table")
    while [ $# -gt 0 ]
    do
        name=$(col_info "$table" $i 1)
        type=$(col_info "$table" $i 2)
        valid_value $type "$1"
        if [ $? -ne 0 ]
        then
            echo "Invalid value for $name: it must be $type (no spaces or special characters)"
            return 1
        fi
        if [ $i -eq $pkn -a -n "$(find_row "$table" "$1")" ]
        then
            echo "Primary key $1 already exists"
            return 1
        fi
        if [ $i -eq 1 ]
        then
            row=$1
        else
            row="$row:$1"
        fi
        let i=$i+1
        shift
    done
    echo "$row" >> "$table"
    echo "Row inserted"
}

function select_rows {
    typeset table=$1 n
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    if [ -n "$2" ]
    then
        n=$(find_row "$table" "$2")
        if [ -z "$n" ]
        then
            echo "No row with primary key $2"
            return 1
        fi
    fi
    echo $(awk -F: '{print $1}' ".$table.meta") | sed 's/ / | /g'
    echo "------------------------------------------------"
    if [ -n "$2" ]
    then
        sed -n "${n}p" "$table" | sed 's/:/ | /g'
    else
        sed 's/:/ | /g' "$table"
        echo "($(wc -l < "$table") rows)"
    fi
}

function delete_row {
    typeset table=$1 n
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    n=$(find_row "$table" "$2")
    if [ -z "$n" ]
    then
        echo "No row with primary key $2"
        return 1
    fi
    sed "${n}d" "$table" > ".$table.tmp"
    mv ".$table.tmp" "$table"
    echo "Row deleted"
}

function update_row {
    typeset table=$1 col=$3 value=$4 n c other
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    n=$(find_row "$table" "$2")
    if [ -z "$n" ]
    then
        echo "No row with primary key $2"
        return 1
    fi
    c=""
    valid_name "$col"
    if [ $? -eq 0 ]
    then
        c=$(awk -F: '{if ($1=="'$col'") print NR}' ".$table.meta")
    fi
    if [ -z "$c" ]
    then
        echo "Column $col does not exist"
        return 1
    fi
    valid_value $(col_info "$table" $c 2) "$value"
    if [ $? -ne 0 ]
    then
        echo "Invalid value for $col: it must be $(col_info "$table" $c 2) (no spaces or special characters)"
        return 1
    fi
    if [ $c -eq $(pk_number "$table") ]
    then
        other=$(find_row "$table" "$value")
        if [ -n "$other" -a "$other" != "$n" ]
        then
            echo "Primary key $value already exists"
            return 1
        fi
    fi
    awk -F: '{
        if (NR=='$n') {
            line=""
            for (i=1; i<=NF; i++) {
                if (i=='$c') field="'$value'"; else field=$i
                if (i==1) line=field; else line=line":"field
            }
            print line
        } else
            print $0
    }' "$table" > ".$table.tmp"
    mv ".$table.tmp" "$table"
    echo "Row updated"
}

function table_menu {
    typeset table pk count i value col
    while true
    do
    PS3="[$1] > "
    select choice in "Create Table" "List Tables" "Drop Table" "Insert into Table" "Select From Table" "Delete From Table" "Update Table" "Back"
    do
        case $choice in
        "Create Table")
            echo "Table name:"
            read table
            echo "Number of columns:"
            read count
            valid_int "$count"
            if [ $? -ne 0 ]
            then
                echo "Not a number"
                break
            fi
            cols=()
            i=1
            while [ $i -le $count ]
            do
                echo "Column $i name:"
                read col
                echo "Column $i type (int or string):"
                read value
                cols[${#cols[@]}]=$col
                cols[${#cols[@]}]=$value
                let i=$i+1
            done
            echo "Primary key column name:"
            read pk
            create_table "$table" "$pk" "${cols[@]}"
            ;;
        "List Tables")
            list_tables
            ;;
        "Drop Table")
            echo "Table name:"
            read table
            drop_table "$table"
            ;;
        "Insert into Table")
            echo "Table name:"
            read table
            table_exists "$table"
            if [ $? -ne 0 ]
            then
                break
            fi
            count=$(wc -l < ".$table.meta")
            cols=()
            i=1
            while [ $i -le $count ]
            do
                echo "$(col_info "$table" $i 1) ($(col_info "$table" $i 2)):"
                read value
                cols[${#cols[@]}]=$value
                let i=$i+1
            done
            insert_row "$table" "${cols[@]}"
            ;;
        "Select From Table")
            echo "Table name:"
            read table
            echo "Primary key value (press Enter for all rows):"
            read value
            select_rows "$table" "$value"
            ;;
        "Delete From Table")
            echo "Table name:"
            read table
            echo "Primary key value of the row to delete:"
            read value
            delete_row "$table" "$value"
            ;;
        "Update Table")
            echo "Table name:"
            read table
            echo "Primary key value of the row to update:"
            read pk
            echo "Column to change:"
            read col
            echo "New value:"
            read value
            update_row "$table" "$pk" "$col" "$value"
            ;;
        "Back")
            break 2
            ;;
        *)
            echo "$REPLY is not one of the choices, try again"
            ;;
        esac
        break
    done
    if [ $? -ne 0 ]
    then
        break
    fi
    done
}
