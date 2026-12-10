function db_exists {
    valid_name "$1"
    if [ $? -eq 0 ]
    then
        if ls "databases/$1" > /dev/null 2>&1
        then
            return 0
        fi
    fi
    echo "Database $1 does not exist"
    return 1
}

function create_db {
    valid_name "$1"
    if [ $? -ne 0 ]
    then
        echo "Invalid name: start with a letter or _ and use only letters, digits and _"
        return 1
    fi
    if ls "databases/$1" > /dev/null 2>&1
    then
        echo "Database $1 already exists"
        return 1
    fi
    mkdir "databases/$1"
    echo "Database $1 created"
}

function list_dbs {
    if [ -z "$(ls databases)" ]
    then
        echo "No databases yet"
    else
        ls databases
    fi
}

function connect_db {
    db_exists "$1"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    cd "databases/$1"
    echo "Connected to $1"
    table_menu "$1"
    cd ../..
}

function drop_db {
    db_exists "$1"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    rm -r "databases/$1"
    echo "Database $1 dropped"
}
