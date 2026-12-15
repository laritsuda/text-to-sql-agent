import duckdb

DB_PATH = "data/olist.duckdb"

def get_schema():
    """"Returns a text description of all tables and columns."""
    con = duckdb.connect(DB_PATH, read_only=True)
    rows = con.execute("""        
        SELECT table_name, column_name, data_type
        FROM information_schema.columns
        ORDER BY table_name, ordinal_position
    """).fetchall()
    con.close()

    schema_text = ""
    current_table = None
    for table_name, column_name, data_type in rows:
        if table_name != current_table:          # new table: write its name
            schema_text += f"\nTable: {table_name}\n"
            current_table = table_name
        schema_text += f" - {column_name} ({data_type})\n"      # one line per column
    return schema_text

if __name__ == "__main__":
    print(get_schema())    