# Bash DBMS

A simple Database Management System written entirely in Bash. It stores data on disk and lets you manage databases and tables through a menu, through SQL statements, or through a graphical interface.

Built as the Bash Shell Scripting project at ITI.

## Features

**Main menu**
- Create Database
- List Databases
- Connect To Database
- Drop Database
- SQL Mode
- GUI Mode

**Table menu** (after connecting to a database)
- Create Table
- List Tables
- Drop Table
- Insert into Table
- Select From Table
- Delete From Table
- Update Table

**Data checks**
- Column datatypes (`int` or `string`) are asked when a table is created and checked on every insert and update.
- A primary key is chosen when a table is created and must be unique on insert and update.

## Requirements

- Bash 4 or newer
- Standard tools: `sed`, `awk`, `grep`, `wc`
- `zenity`, only for GUI Mode

## Run

```bash
git clone https://github.com/Abdelrahman0122/bash-dbms.git
cd bash-dbms
chmod +x main.sh
./main.sh
```

Run it from inside the project folder.

## Usage

Type the number of a menu item and press Enter, then answer the questions.

```
1) Create Database      4) Drop Database        7) Exit
2) List Databases       5) SQL Mode
3) Connect To Database  6) GUI Mode
Main menu >
```

Example session:

| Step | Input |
|---|---|
| Create a database | `1`, then `school` |
| Connect to it | `3`, then `school` |
| Create a table | `1`, then `students`, `3`, `id` `int`, `name` `string`, `age` `int`, primary key `id` |
| Insert a row | `4`, then `students`, `1`, `Ahmed`, `20` |
| Show all rows | `5`, then `students`, then Enter |
| Update a row | `7`, then `students`, `1`, `age`, `21` |
| Delete a row | `6`, then `students`, `1` |

## SQL mode

Choose `5` from the main menu and type one statement per line. Type `exit` to return to the menu.

```sql
create database school;
show databases;
use school;
create table students (id int primary key, name string, age int);
show tables;
insert into students values (1, Ahmed, 20);
select * from students;
select * from students where id = 1;
update students set age = 21 where id = 1;
delete from students where id = 1;
drop table students;
drop database school;
```

Keywords work in any letter case. `WHERE` works on the primary key column only.

## GUI mode

Choose `6` from the main menu. It needs a graphical desktop and zenity:

```bash
sudo apt install zenity
```

The GUI offers the same operations as the menus. Databases, tables and rows are picked by clicking, and Create Table, Insert and Update are each a single form.

## How data is stored

- A database is a directory inside `databases/`.
- A table is two files inside that directory:
  - `students` holds the rows, one per line, fields separated by `:`
  - `.students.meta` holds one line per column: `name:type:pk`

```
databases/
└── school/
    ├── students          1:Ahmed:20
    └── .students.meta    id:int:pk
                          name:string:
                          age:int:
```

## Project structure

| File | Contents |
|---|---|
| `main.sh` | Validation functions and the main menu |
| `db.sh` | Database functions: create, list, connect, drop |
| `table.sh` | Table functions and the table menu |
| `sql.sh` | SQL mode: parses a statement and calls the same functions |
| `gui.sh` | GUI mode built on zenity |

All three interfaces call the same functions, so the datatype and primary key checks are shared.

## Limitations

- Datatypes are `int` and `string` only.
- Values cannot contain spaces. Strings allow letters, digits and `_ . @ -`.
- Names of databases, tables and columns start with a letter or `_` and contain only letters, digits and `_`.
- Select, update and delete locate a row by its primary key.
- `SELECT` supports `*` only, not a list of columns.
