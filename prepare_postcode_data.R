library(httr2)

req <- request("https://api.os.uk/downloads/v1/products/OpenNames/downloads?area=GB&format=GeoPackage&redirect") |>
    req_headers("key" = "Qo6MHqqEPEXfJJGq9OGyZHsnfGppEJcD")


response <- req_perform(req)

response |>
    resp_body_raw() |>
    writeBin("postcodes_gpkg.zip")

library(sf)

postcodes <- read_sf("opname_gb.gpkg")

postcodes |>
    filter(
        local_type == "Postcode",
        country == "England"
    ) |>
    slice_sample(n = 100) |>
    select(name1) |>
    st_transform(crs = 4326) |>
    st_write("test.csv", layer_options = "GEOMETRY=AS_XY")
