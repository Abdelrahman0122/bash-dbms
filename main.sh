#!/usr/bin/bash

ls databases > /dev/null 2>&1
if [ $? -ne 0 ]
then
    mkdir databases
fi

function valid_name {
    if [[ $1 = [a-zA-Z_]*([a-zA-Z0-9_]) ]]
    then
        return 0
    fi
    return 1
}

function valid_int {
    if [[ $1 = ?(-)+([0-9]) ]]
    then
        return 0
    fi
    return 1
}

function valid_value {
    if [ "$1" = int ]
    then
        valid_int "$2"
        return $?
    fi
    if [[ $2 = [a-zA-Z0-9_.@]*([a-zA-Z0-9_.@-]) ]]
    then
        return 0
    fi
    return 1
}

source ./db.sh
source ./table.sh
source ./sql.sh
source ./gui.sh

while true
do
    PS3="Main menu > "
    select choice in "Create Database" "List Databases" "Connect To Database" "Drop Database" "SQL Mode" "GUI Mode" "Exit"
    do
        case $choice in
        "Create Database")
            echo "Database name:"
            read name
            create_db "$name"
            ;;
        "List Databases")
            list_dbs
            ;;
        "Connect To Database")
            echo "Database name:"
            read name
            connect_db "$name"
            ;;
        "Drop Database")
            echo "Database name:"
            read name
            drop_db "$name"
            ;;
        "SQL Mode")
            sql_mode
            ;;
        "GUI Mode")
            gui_mode
            ;;
        "Exit")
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
